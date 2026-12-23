import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../core/widgets/custom_snackbar.dart';
import '../../data/models/notification_model.dart';
import '../../data/services/api_service.dart';
import '../../data/services/gaushala_session_service.dart';
import '../../data/services/session_manager.dart';
import '../../data/services/storage_service.dart';
import '../../routes/app_routes.dart';

/// Centralized Controller for In-App Notifications and Real-time Alert Badges.
/// Maintains automatic background polling for live due dose alerts.
class NotificationController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  final GaushalaSessionService _gaushalaService = Get.find<GaushalaSessionService>();
  final StorageService _storageService = Get.find<StorageService>();

  final RxInt unreadCount = 0.obs;
  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  final RxList<NotificationModel> farmWarningAlerts = <NotificationModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isMarkingAllRead = false.obs;
  final RxnBool filterOnlyUnread = RxnBool(null); // null = all, true = only unread
  final RxString filterMode = 'ALL'.obs; // 'ALL', 'WARNINGS', 'UNREAD'

  Timer? _pollingTimer;

  String get _currentGaushalaId => _gaushalaService.selectedGaushalaId;

  /// Real badge count for the bell icon (DB notifications only)
  int get totalUnreadCount => unreadCount.value;

  /// Total alerts and notifications count
  int get totalAlertsCount => notifications.length;

  /// Total active warnings count
  int get unreadWarningsCount => notifications.where((n) {
        final t = (n.type ?? '').toUpperCase();
        return (t.contains('WARN') || t.contains('ALERT') || n.title.contains('⚠️')) && !n.isRead;
      }).length;

  /// Filtered notifications list for the notification drawer / sheet
  List<NotificationModel> get displayedNotifications {
    final mode = filterMode.value;
    if (mode == 'WARNINGS') {
      return notifications.where((n) {
        final t = (n.type ?? '').toUpperCase();
        return t.contains('WARN') || t.contains('ALERT') || n.title.contains('⚠️');
      }).toList();
    } else if (mode == 'UNREAD') {
      return notifications.where((n) => !n.isRead).toList();
    } else {
      // ALL
      return notifications;
    }
  }

  @override
  void onInit() {
    super.onInit();
    SessionManager.registerCache('notifications', () {
      notifications.clear();
      farmWarningAlerts.clear();
      unreadCount.value = 0;
    });
    if (_storageService.hasToken) {
      fetchUnreadCount();
      fetchNotifications(isSilent: true);
      _startPeriodicPolling();
    }

    // Auto-refresh when active gaushala changes
    ever(_gaushalaService.selectedGaushala, (_) {
      farmWarningAlerts.clear();
      fetchUnreadCount();
      fetchNotifications(isSilent: true);
    });
  }

  @override
  void onClose() {
    _pollingTimer?.cancel();
    super.onClose();
  }

  void _startPeriodicPolling() {
    _pollingTimer?.cancel();
    // Poll unread count every 45 seconds to keep alerts synchronized
    _pollingTimer = Timer.periodic(const Duration(seconds: 45), (_) {
      if (_storageService.hasToken && _currentGaushalaId.isNotEmpty) {
        fetchUnreadCount();
      }
    });
  }

  /// Sets or updates live farm warnings in the notification pipeline (deprecated for app open)
  void syncFarmWarnings(List<NotificationModel> warnings, {bool notifyIfNew = false}) {
    // Farm warnings are shown directly in Dashboard Smart Alerts Center
    // and not merged into user notifications on app open.
    farmWarningAlerts.clear();
  }

  /// Fetches unread alert count for the app header bell badge
  Future<void> fetchUnreadCount() async {
    final gId = _currentGaushalaId;
    if (gId.isEmpty) return;

    try {
      final count = await _apiService.getNotificationUnreadCount(gaushalaId: gId);
      unreadCount.value = count;
    } catch (e) {
      if (kDebugMode) print('[NotificationController] fetchUnreadCount error: $e');
    }
  }

  /// Fetches notifications list with optional read/unread filter
  Future<void> fetchNotifications({bool isSilent = false}) async {
    final gId = _currentGaushalaId;
    if (gId.isEmpty) return;

    if (!isSilent) isLoading.value = true;

    try {
      final result = await _apiService.getNotifications(
        gaushalaId: gId,
        isRead: filterOnlyUnread.value,
        page: 1,
        limit: 50,
      );

      notifications.assignAll(result.items);
      unreadCount.value = result.unreadCount;
    } catch (e) {
      if (kDebugMode) print('[NotificationController] fetchNotifications error: $e');
    } finally {
      if (!isSilent) isLoading.value = false;
    }
  }

  /// Sets notification filter mode: 'ALL', 'WARNINGS', or 'UNREAD'
  void setFilterMode(String mode) {
    if (filterMode.value == mode) return;
    filterMode.value = mode;
    if (mode == 'UNREAD') {
      filterOnlyUnread.value = true;
    } else {
      filterOnlyUnread.value = null;
    }
    fetchNotifications();
  }

  /// Sets notification filter: all vs unread (backward-compatible)
  void setFilter(bool? onlyUnread) {
    if (onlyUnread == true) {
      setFilterMode('UNREAD');
    } else {
      setFilterMode('ALL');
    }
  }

  /// Marks a single notification as read and navigates intelligently by category
  Future<void> onNotificationTapped(NotificationModel notification) async {
    // Mark as read immediately if not already read
    if (!notification.isRead) {
      final index = notifications.indexWhere((n) => n.id == notification.id);
      if (index != -1) {
        notifications[index] = notification.copyWith(isRead: true, readAt: DateTime.now());
        if (unreadCount.value > 0) unreadCount.value--;
      }
      _apiService.markNotificationAsRead(notification.id);
    }

    // Close open drawer / bottom sheet if currently displayed
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
      Get.back();
    }

    // Intelligent Route Navigation by Notification Type & Target
    final type = (notification.type ?? '').toUpperCase();
    if (notification.treatmentId != null && notification.treatmentId!.isNotEmpty) {
      Get.toNamed(
        AppRoutes.treatmentDetails,
        arguments: {'treatmentId': notification.treatmentId},
      );
    } else if (type.contains('MILK')) {
      Get.toNamed(AppRoutes.milk);
    } else if (type.contains('MED') || type.contains('PHARM')) {
      Get.toNamed(AppRoutes.medicalStock);
    } else if (type.contains('FEED')) {
      Get.toNamed(AppRoutes.feedItems);
    } else if (type.contains('HEAT')) {
      Get.toNamed(AppRoutes.heats);
    } else if (type.contains('BREED') || type.contains('MATING') || type.contains('PD')) {
      Get.toNamed(AppRoutes.matings);
    } else if (type.contains('SHED') || type.contains('HOUS')) {
      Get.toNamed(AppRoutes.sheds);
    } else if (type.contains('COW') || type.contains('CATTLE')) {
      Get.toNamed(AppRoutes.cows);
    } else {
      // General treatment or health alert -> navigate to treatments list
      Get.toNamed(AppRoutes.treatments);
    }
  }

  /// Marks a single notification as read
  Future<void> markAsRead(NotificationModel notification) async {
    if (notification.isRead) return;

    final index = notifications.indexWhere((n) => n.id == notification.id);
    if (index != -1) {
      notifications[index] = notification.copyWith(isRead: true, readAt: DateTime.now());
      if (unreadCount.value > 0) unreadCount.value--;
    }

    final success = await _apiService.markNotificationAsRead(notification.id);
    if (!success) {
      fetchUnreadCount();
    }
  }

  /// Marks all notifications for active Gaushala as read
  Future<void> markAllAsRead() async {
    for (int i = 0; i < notifications.length; i++) {
      notifications[i] = notifications[i].copyWith(isRead: true, readAt: DateTime.now());
    }
    unreadCount.value = 0;

    final gId = _currentGaushalaId;
    if (gId.isEmpty) return;

    isMarkingAllRead.value = true;
    try {
      final success = await _apiService.markAllNotificationsAsRead(gId);
      if (success) {
        CustomSnackbar.showSuccess(
          title: 'Notifications',
          message: 'All notifications marked as read',
        );
      } else {
        fetchUnreadCount();
      }
    } catch (e) {
      CustomSnackbar.showError(
        title: 'Error',
        message: 'Could not mark all notifications as read',
      );
    } finally {
      isMarkingAllRead.value = false;
    }
  }

  /// Deletes a single notification
  Future<void> deleteNotification(NotificationModel notification) async {
    final wasUnread = !notification.isRead;
    notifications.removeWhere((n) => n.id == notification.id);
    if (wasUnread && unreadCount.value > 0) {
      unreadCount.value--;
    }

    final success = await _apiService.deleteNotification(notification.id);
    if (!success) {
      CustomSnackbar.showError(
        title: 'Error',
        message: 'Failed to delete notification',
      );
      fetchNotifications(isSilent: true);
    }
  }
}
