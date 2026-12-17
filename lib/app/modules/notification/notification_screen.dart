import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/values/app_colors.dart';
import '../../core/widgets/custom_loader.dart';
import '../../routes/app_routes.dart';
import 'notification_controller.dart';
import 'widgets/notification_card.dart';

/// Full-page dedicated Notification and Farm Warnings Screen.
/// Provides native mobile UX with full scrolling, pull-to-refresh,
/// multi-category filters, and responsive zero-overflow header.
class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<NotificationController>()
        ? Get.find<NotificationController>()
        : Get.put(NotificationController(), permanent: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.notifications.isEmpty && !controller.isLoading.value) {
        controller.fetchNotifications(isSilent: true);
      }
    });

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF7F9F5),
      appBar: AppBar(
        titleSpacing: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Get.offAllNamed(AppRoutes.dashboard);
            }
          },
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Flexible(
              child: Text(
                'Notifications',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            Obx(() {
              final unread = controller.totalUnreadCount;
              if (unread <= 0) return const SizedBox.shrink();
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }),
          ],
        ),
        actions: [
          // Mark all as read button
          Obx(() {
            final unread = controller.totalUnreadCount;
            if (unread <= 0) return const SizedBox.shrink();
            return IconButton(
              onPressed: controller.isMarkingAllRead.value ? null : controller.markAllAsRead,
              tooltip: 'Mark all as read',
              icon: controller.isMarkingAllRead.value
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(PhosphorIconsRegular.checks, size: 20),
            );
          }),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'Refresh Notifications',
            onPressed: () => controller.fetchNotifications(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  width: 0.8,
                ),
              ),
            ),
            child: Obx(() {
              final mode = controller.filterMode.value;
              final unread = controller.totalUnreadCount;
              final warningCount = controller.unreadWarningsCount;
              final total = controller.totalAlertsCount;

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _buildFilterChip(
                      context,
                      label: 'All Alerts',
                      badgeCount: total,
                      isSelected: mode == 'ALL',
                      onTap: () => controller.setFilterMode('ALL'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      context,
                      label: 'Warnings',
                      badgeCount: warningCount,
                      isWarningBadge: true,
                      isSelected: mode == 'WARNINGS',
                      onTap: () => controller.setFilterMode('WARNINGS'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      context,
                      label: 'Unread Only',
                      badgeCount: unread,
                      isSelected: mode == 'UNREAD',
                      onTap: () => controller.setFilterMode('UNREAD'),
                    ),
                  ],
                ),
              );
            }),
          ),

          // Main Notifications List
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CustomInlineLoader(size: 28));
              }

              final items = controller.displayedNotifications;
              if (items.isEmpty) {
                final isWarningFilter = controller.filterMode.value == 'WARNINGS';
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isWarningFilter
                                ? PhosphorIconsRegular.shieldCheck
                                : PhosphorIconsRegular.bellSimpleSlash,
                            size: 44,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          isWarningFilter ? 'No Active Warnings' : 'No Alerts or Notifications',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isWarningFilter
                              ? 'All cattle health, treatments, milk production, and sheds are operating normally!'
                              : (controller.filterMode.value == 'UNREAD'
                                  ? 'You have reviewed and cleared all pending notifications!'
                                  : 'All cattle schedules, health alerts, and stocks are currently up-to-date.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                          ),
                        ),
                        const SizedBox(height: 18),
                        OutlinedButton.icon(
                          onPressed: () => controller.fetchNotifications(),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Refresh Alerts'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.fetchNotifications(isSilent: true),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  itemCount: items.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final notif = items[index];
                    return NotificationCard(
                      notification: notif,
                      onTap: () => controller.onNotificationTapped(notif),
                      onDelete: () => controller.deleteNotification(notif),
                      onMarkRead: () => controller.markAsRead(notif),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context, {
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    int? badgeCount,
    bool isWarningBadge = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : (isDark ? AppColors.surfaceDark : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
              ),
            ),
            if (badgeCount != null && badgeCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white
                      : (isWarningBadge ? const Color(0xFFF59E0B) : AppColors.error),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badgeCount',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? AppColors.primary
                        : Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
