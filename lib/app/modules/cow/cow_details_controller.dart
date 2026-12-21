import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/values/app_colors.dart';
import '../../core/values/permission_constants.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_snackbar.dart';
import '../../data/models/cow_model.dart';
import '../../data/models/cow_reproduction_report_models.dart';
import '../../data/models/user_model.dart';
import '../../data/services/api_service.dart';
import '../../data/services/permission_service.dart';
import '../../data/services/storage_service.dart';
import '../../routes/app_routes.dart';
import '../mating/dialogs/direct_calving_dialog.dart';
import '../mating/dialogs/direct_pregnancy_dialog.dart';
import 'cow_controller.dart';
import 'widgets/shed_transfer_history_dialog.dart';

/// Controller for dedicated Cow Details Screen.
/// Provides full reactive state, status actions, shed transfers, and edit navigation.
class CowDetailsController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  final StorageService _storageService = Get.find<StorageService>();

  PermissionService? get _permissionService =>
      Get.isRegistered<PermissionService>() ? Get.find<PermissionService>() : null;

  final Rxn<CowModel> cow = Rxn<CowModel>();
  final RxBool isLoading = false.obs;
  final RxBool isSidebarCollapsed = false.obs;
  final Rxn<UserModel> currentUser = Rxn<UserModel>();
  final RxBool isUpdatingStatus = false.obs;
  final RxBool isLoadingReproductionReport = false.obs;
  final RxString reproductionReportError = ''.obs;
  final Rxn<ReproductionReportRow> reproductionRow =
      Rxn<ReproductionReportRow>();

  @override
  void onInit() {
    super.onInit();
    currentUser.value = _storageService.getUser();
    _loadCow();
    fetchReproductionReport();
  }

  Future<void> fetchReproductionReport() async {
    final current = cow.value;
    if (current == null || !current.isFemale || current.id.isEmpty) return;

    isLoadingReproductionReport.value = true;
    reproductionReportError.value = '';
    try {
      final res = await _apiService.fetchCowReproductionReport(
        gaushalaId: current.gaushala?.id,
        cowId: current.id,
      );
      if (res.rows.isNotEmpty) {
        reproductionRow.value = res.rows.first;
      } else if (res.sheds.isNotEmpty && res.sheds.first.rows.isNotEmpty) {
        reproductionRow.value = res.sheds.first.rows.first;
      } else {
        reproductionRow.value = null;
      }
    } catch (e) {
      reproductionReportError.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoadingReproductionReport.value = false;
    }
  }

  void _loadCow() {
    final args = Get.arguments;
    if (args is Map) {
      if (args['cow'] is CowModel) {
        cow.value = args['cow'] as CowModel;
      }
    }

    final id = cow.value?.id ??
        (args is Map ? args['cowId']?.toString() : null) ??
        Get.parameters['id'];

    if (cow.value == null && id != null && id.isNotEmpty) {
      if (Get.isRegistered<CowController>()) {
        final found = Get.find<CowController>().cows.firstWhereOrNull((c) => c.id == id);
        if (found != null) {
          cow.value = found;
        }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Permissions
  // ---------------------------------------------------------------------------
  bool get canEditCow =>
      _permissionService?.canEdit(PermissionModules.cow, PermissionSubModules.cowList) ??
      (currentUser.value?.isAdmin ?? false);

  bool get canDeleteCow =>
      _permissionService?.canDelete(PermissionModules.cow, PermissionSubModules.cowList) ??
      (currentUser.value?.isAdmin ?? false);

  bool get canTransferShed =>
      (_permissionService?.canAdd(PermissionModules.cow, PermissionSubModules.shedTransfer) ?? false) ||
      (_permissionService?.canAdd(PermissionModules.shed, PermissionSubModules.shedTransfer) ?? false) ||
      (currentUser.value?.isAdmin ?? false);

  bool get canViewShedTransferHistory =>
      (_permissionService?.canView(PermissionModules.cow, PermissionSubModules.shedTransfer) ?? false) ||
      (_permissionService?.canView(PermissionModules.shed, PermissionSubModules.shedTransfer) ?? false) ||
      (currentUser.value?.isAdmin ?? false);

  bool get canAddMating =>
      _permissionService?.canAdd(PermissionModules.cowMating, PermissionSubModules.matingList) ??
      (currentUser.value?.isAdmin ?? true);

  Future<void> openDirectPregnancyDialog(BuildContext context) async {
    final current = cow.value;
    if (current == null || !current.isFemale) return;
    await DirectPregnancyDialog.show(
      context,
      preselectedCow: current,
      onSaved: () {
        fetchReproductionReport();
        if (Get.isRegistered<CowController>()) {
          Get.find<CowController>().refreshCows();
        }
      },
    );
  }

  Future<void> openDirectCalvingDialog(BuildContext context) async {
    final current = cow.value;
    if (current == null || !current.isFemale) return;
    await DirectCalvingDialog.show(
      context,
      preselectedCow: current,
      onSaved: () {
        fetchReproductionReport();
        if (Get.isRegistered<CowController>()) {
          Get.find<CowController>().refreshCows();
        }
      },
    );
  }

  void toggleSidebar() {
    isSidebarCollapsed.toggle();
  }

  void logout() {
    _storageService.removeToken();
    _storageService.removeUser();
    Get.offAllNamed(AppRoutes.auth);
  }

  void copyToClipboard(String text, String label) {
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    CustomSnackbar.showInfo(
      title: 'Copied',
      message: '$label copied to clipboard',
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation & Actions
  // ---------------------------------------------------------------------------

  /// Navigate to Edit Cow Screen with immediate reactive reflection
  Future<void> goToEditCow() async {
    final current = cow.value;
    if (current == null) return;

    if (!canEditCow) {
      CustomSnackbar.showWarning(
        title: 'Access Denied',
        message: 'You do not have permission to edit cattle records.',
      );
      return;
    }

    if (!current.canEdit) {
      CustomSnackbar.showWarning(
        title: 'Action Not Allowed',
        message: 'Cannot edit a ${current.statusDisplay.toLowerCase()} cattle record.',
      );
      return;
    }

    final result = await Get.toNamed(
      AppRoutes.editCow,
      arguments: {
        'isEdit': true,
        'cow': current,
        'gaushalaId': current.gaushala?.id,
      },
    );

    if (result is CowModel) {
      cow.value = result;
      _syncCowWithController(result);
    } else if (result == true) {
      _refreshFromCowController();
    }
  }

  /// Open Shed Transfer Dialog modal
  Future<void> openShedTransfer(BuildContext context) async {
    final current = cow.value;
    if (current == null) return;

    final cowCtrl = Get.isRegistered<CowController>()
        ? Get.find<CowController>()
        : Get.put(CowController());

    await cowCtrl.openShedTransferDialog(context, cow: current);
    _refreshFromCowController();
  }

  /// Open Shed Transfer History Dialog modal
  Future<void> openShedTransferHistory(BuildContext context) async {
    final current = cow.value;
    if (current == null) return;

    if (Get.isRegistered<CowController>()) {
      await Get.find<CowController>().openShedTransferHistoryDialog(context, cow: current);
    } else {
      await ShedTransferHistoryDialog.show(
        context: context,
        gaushalaId: current.gaushala?.id,
        gaushalaName: current.gaushala?.gaushalaName,
        cowId: current.id,
        cow: current,
      );
    }
  }

  /// Alias for viewShedHistory
  Future<void> viewShedHistory(BuildContext context) => openShedTransferHistory(context);

  /// Toggle Active / InActive Status with interactive confirmation
  Future<void> toggleStatus(BuildContext context) async {
    final current = cow.value;
    if (current == null) return;

    if (!canEditCow) {
      CustomSnackbar.showWarning(
        title: 'Access Denied',
        message: 'You do not have permission to change cattle status.',
      );
      return;
    }

    if (Get.isRegistered<CowController>()) {
      await Get.find<CowController>().confirmToggleCowStatus(context, current);
      _refreshFromCowController();
    } else {
      final willBeActive = !current.isActive;
      final actionColor = willBeActive ? AppColors.primary : const Color(0xFFD97706);
      final isDark = Theme.of(context).brightness == Brightness.dark;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(willBeActive ? 'Activate Cattle' : 'Deactivate Cattle'),
          content: Text(
            'Are you sure you want to ${willBeActive ? "activate" : "deactivate"} cattle "${current.tagId}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            CustomButton(
              text: willBeActive ? 'Activate' : 'Deactivate',
              backgroundColor: actionColor,
              textColor: Colors.white,
              onPressed: () => Navigator.of(dialogCtx).pop(true),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        try {
          isUpdatingStatus.value = true;
          final success = await _apiService.updateCowStatus(current.id, willBeActive);
          if (success) {
            cow.value = current.copyWith(isActive: willBeActive);
            CustomSnackbar.showSuccess(
              title: 'Status Updated',
              message: 'Tag ${current.tagId} is now ${willBeActive ? "Active" : "InActive"}.',
            );
          }
        } catch (_) {
        } finally {
          isUpdatingStatus.value = false;
        }
      }
    }
  }

  /// Mark cattle as died
  Future<void> markDied(BuildContext context) async {
    final current = cow.value;
    if (current == null) return;

    if (Get.isRegistered<CowController>()) {
      await Get.find<CowController>().showMarkDiedDialog(context, current);
      _refreshFromCowController();
    }
  }

  void _syncCowWithController(CowModel updated) {
    if (Get.isRegistered<CowController>()) {
      final ctrl = Get.find<CowController>();
      final index = ctrl.cows.indexWhere((c) => c.id == updated.id);
      if (index != -1) {
        ctrl.cows[index] = updated;
        ctrl.cows.refresh();
      }
    }
  }

  void _refreshFromCowController() {
    if (Get.isRegistered<CowController>()) {
      final ctrl = Get.find<CowController>();
      final currentId = cow.value?.id;
      if (currentId != null) {
        final found = ctrl.cows.firstWhereOrNull((c) => c.id == currentId);
        if (found != null) {
          cow.value = found;
        }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Date & Age Formatters
  // ---------------------------------------------------------------------------
  String formatDate(String? rawDate) {
    if (rawDate == null || rawDate.trim().isEmpty) return 'Not recorded';
    final parsed = DateTime.tryParse(rawDate);
    if (parsed != null) {
      return DateFormat('dd MMM yyyy').format(parsed);
    }
    return rawDate;
  }

  String calculateAge(String? rawDate) {
    if (rawDate == null || rawDate.trim().isEmpty) return '';
    final dob = DateTime.tryParse(rawDate);
    if (dob == null) return '';
    final now = DateTime.now();
    if (dob.isAfter(now)) return '';
    final difference = now.difference(dob);
    final days = difference.inDays;
    final years = days ~/ 365;
    final months = (days % 365) ~/ 30;
    if (years > 0 && months > 0) {
      return '$years yr${years > 1 ? 's' : ''}, $months mo${months > 1 ? 's' : ''}';
    } else if (years > 0) {
      return '$years yr${years > 1 ? 's' : ''}';
    } else if (months > 0) {
      return '$months mo${months > 1 ? 's' : ''}';
    } else {
      final weeks = days ~/ 7;
      if (weeks > 0) return '$weeks wk${weeks > 1 ? 's' : ''}';
      return '$days day${days > 1 ? 's' : ''}';
    }
  }
}
