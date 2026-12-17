import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/values/permission_constants.dart';
import '../../../data/services/gaushala_session_service.dart';
import '../../../data/services/permission_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../routes/app_routes.dart';
import '../dashboard_controller.dart';
import 'unassigned_shed_alert_card.dart';

/// Purpose-built Mobile Dashboard view for Ayushka Cattle Management Portal.
/// Features:
/// 1. Compact Hero Header with zero overflow bugs & live warning notification button
/// 2. Compact Daily Data Telemetry (Milk, Herd, Treatments, Fridge)
/// 3. Prominent Daily Operations Menu (Cattle, Milk, Treatments, Medical Stock, Feed)
/// 4. Warnings and alerts routed through notification bell and interactive notifications
/// 5. Strict omission of Web-only Master Catalogs (including Barn Sheds master)
class MobileDashboardView extends StatelessWidget {
  final DashboardController controller;

  const MobileDashboardView({
    super.key,
    required this.controller,
  });

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _getActiveShift() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) {
      return 'Morning Milking Active';
    } else if (hour >= 16 && hour < 21) {
      return 'Evening Milking Active';
    } else {
      return 'Rest & Feeding Phase';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Compact Mobile Station Banner with Live Warning Notification Button
        _buildCompactHeroBanner(context, isDark),
        const SizedBox(height: 12),

        // 1.5. Dynamic Housing Alert: Cattle Without Assigned Shed
        Obx(
          () => controller.unassignedShedCows.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: UnassignedShedAlertCard(
                    controller: controller,
                    isCompact: true,
                  ),
                )
              : const SizedBox.shrink(),
        ),

        // 2. Compact Daily Data Section ("daliy data ... thoda place par")
        _buildDailyTelemetrySection(context, isDark),
        const SizedBox(height: 18),

        // 3. Complete App Modules Launcher ("App Na Menu")
        _buildAppModulesSection(context, isDark),
        const SizedBox(height: 24),
      ],
    );
  }

  // -------------------------------------------------------------
  // 1. COMPACT HERO BANNER (No horizontal or vertical overflows)
  // -------------------------------------------------------------
  Widget _buildCompactHeroBanner(BuildContext context, bool isDark) {
    final gaushalaService = Get.isRegistered<GaushalaSessionService>()
        ? Get.find<GaushalaSessionService>()
        : null;
    final userName = controller.currentUser.value?.name ?? 'Supervisor';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF132B1A), const Color(0xFF1A3B24)]
              : [const Color(0xFF1B432A), const Color(0xFF2C633E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B432A).withValues(alpha: isDark ? 0.35 : 0.2),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Live status row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5.5,
                      height: 5.5,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4.5),
                    const Text(
                      'ONLINE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(PhosphorIconsRegular.clockCountdown, size: 10.5, color: Color(0xFFFBBF24)),
                      const SizedBox(width: 4.5),
                      Flexible(
                        child: Text(
                          _getActiveShift(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFFDE68A),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Greeting & Station
          Text(
            '${_getGreeting()}, $userName! 👋',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          if (gaushalaService != null)
            Obx(
              () => Text(
                '${gaushalaService.selectedGaushalaName} • Smart Wellness',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            )
          else
            Text(
              'Ayushka Station • Smart Wellness',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),

          // Warning notification chip: Tapping opens the slide-over notification drawer
          Obx(() {
            final totalAlerts = controller.alertCounts.value.totalAlerts + controller.unassignedShedCows.length;
            final critical = controller.alertCounts.value.criticalCases;
            if (totalAlerts == 0) return const SizedBox.shrink();

            return InkWell(
              onTap: () => Get.toNamed(AppRoutes.notifications),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                margin: const EdgeInsets.only(top: 7),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFFBBF24).withValues(alpha: 0.8),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFBBF24),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: RichText(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: const TextStyle(color: Colors.white, fontSize: 10),
                          children: [
                            const TextSpan(
                              text: 'WARNING: ',
                              style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFFDE68A)),
                            ),
                            TextSpan(text: '$totalAlerts active warnings • Tap to view'),
                            if (critical > 0)
                              TextSpan(
                                text: ' ($critical critical)',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFFCA5A5)),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 14,
                      color: Color(0xFFFDE68A),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 10),

          // Fast Action Buttons Row
          Row(
            children: [
              Expanded(
                child: _MobileHeroButton(
                  icon: PhosphorIconsRegular.plusCircle,
                  label: 'Register Cattle',
                  isPrimary: true,
                  onTap: () => Get.toNamed(AppRoutes.addCow),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MobileHeroButton(
                  icon: PhosphorIconsRegular.dropHalfBottom,
                  label: 'Milking Log',
                  isPrimary: false,
                  onTap: () => Get.toNamed(AppRoutes.milk),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 2. COMPACT DAILY DATA SECTION ("daliy data ... thoda place par")
  // -------------------------------------------------------------
  Widget _buildDailyTelemetrySection(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  PhosphorIconsRegular.chartLineUp,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Today\'s Daily Telemetry',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
              ],
            ),
            InkWell(
              onTap: controller.refreshFarmData,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      Icons.refresh_rounded,
                      size: 13,
                      color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'Live',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 2x2 Compact Metric Grid
        Row(
          children: [
            // 1. Today's Milk
            Expanded(
              child: Obx(() {
                final total = controller.todayMilkProduced.value;
                final morning = controller.todayMorningProduced.value;
                final evening = controller.todayEveningProduced.value;
                return _DailyMetricCard(
                  icon: PhosphorIconsRegular.dropHalfBottom,
                  title: 'Today Milk',
                  value: '${total.toStringAsFixed(1)} L',
                  subtitle: 'M: ${morning.toStringAsFixed(1)} • E: ${evening.toStringAsFixed(1)}',
                  accentColor: const Color(0xFFF59E0B),
                  bgColor: isDark ? const Color(0xFF261D10) : const Color(0xFFFFFBEB),
                  borderColor: const Color(0xFFFDE68A),
                  isDark: isDark,
                  onTap: () => Get.toNamed(AppRoutes.milk),
                );
              }),
            ),
            const SizedBox(width: 10),

            // 2. Herd Strength
            Expanded(
              child: Obx(() {
                final total = controller.registeredCattleCount.value;
                final females = controller.femaleCattleCount.value;
                final males = controller.maleCattleCount.value;
                return _DailyMetricCard(
                  icon: PhosphorIconsRegular.cow,
                  title: 'Active Cattle',
                  value: '$total Head',
                  subtitle: '$females Female • $males Male',
                  accentColor: const Color(0xFF10B981),
                  bgColor: isDark ? const Color(0xFF10281D) : const Color(0xFFECFDF5),
                  borderColor: const Color(0xFFA7F3D0),
                  isDark: isDark,
                  onTap: () => Get.toNamed(AppRoutes.cows),
                );
              }),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // 3. Treatment Doses Due
            Expanded(
              child: Obx(() {
                final doses = controller.alertCounts.value.treatmentDueDoses;
                final critical = controller.alertCounts.value.criticalCases;
                return _DailyMetricCard(
                  icon: PhosphorIconsRegular.firstAidKit,
                  title: 'Doses Due',
                  value: doses > 0 ? '$doses Scheduled' : (critical > 0 ? '$critical Alert' : '0 Pending'),
                  subtitle: critical > 0 ? '$critical Critical triage' : 'All cattle up to date',
                  accentColor: const Color(0xFFEF4444),
                  bgColor: isDark ? const Color(0xFF281313) : const Color(0xFFFEF2F2),
                  borderColor: const Color(0xFFFECACA),
                  isDark: isDark,
                  onTap: () => Get.toNamed(AppRoutes.treatments),
                );
              }),
            ),
            const SizedBox(width: 10),

            // 4. Cold Storage Available
            Expanded(
              child: Obx(() {
                final fridge = controller.fridgeMilkAvailable.value;
                return _DailyMetricCard(
                  icon: PhosphorIconsRegular.snowflake,
                  title: 'Cold Storage',
                  value: '${fridge.toStringAsFixed(1)} L',
                  subtitle: 'Bulk Fridge Stock',
                  accentColor: const Color(0xFF3B82F6),
                  bgColor: isDark ? const Color(0xFF111E30) : const Color(0xFFEFF6FF),
                  borderColor: const Color(0xFFBFDBFE),
                  isDark: isDark,
                  onTap: () => Get.toNamed(AppRoutes.milk),
                );
              }),
            ),
          ],
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // 3. COMPLETE APP MODULES HUB ("App Na Menu")
  // -------------------------------------------------------------
  Widget _buildAppModulesSection(BuildContext context, bool isDark) {
    return Obx(() {
      final perm = Get.isRegistered<PermissionService>() ? Get.find<PermissionService>() : null;
      final activeUser = controller.currentUser.value ??
          (Get.isRegistered<StorageService>() ? Get.find<StorageService>().getUser() : null);
      final bool isSuperAdminUser = activeUser?.isSuperAdmin ?? (perm != null ? perm.isSuperAdmin : false);
      final bool isAdminUser = isSuperAdminUser || (activeUser?.isAdmin ?? false) || (perm != null && perm.isAdmin);
      bool hasAccess(String m, String s) =>
          isAdminUser || (perm != null && perm.hasMenuAccess(m, s));
      bool hasAnyAccess(String m, List<String> subs) =>
          isAdminUser || (perm != null && perm.hasAnyMenuAccess(m, subs));
      bool isModVisible(String m) =>
          isAdminUser || (perm != null && perm.isModuleVisible(m));

      // Read reactive stats safely inside Obx
      final cattleCount = controller.registeredCattleCount.value;
      final milkProduced = controller.todayMilkProduced.value;
      final alerts = controller.alertCounts.value;
      final criticalCases = alerts.criticalCases;
      final treatmentDoses = alerts.treatmentDueDoses;
      final repeatHeats = controller.repeatHeatAlerts.length;
      final activeHeats = controller.activeHeats.length;
      final pendingPDs = controller.pendingPDMatings.length;
      final repeatBreeders = controller.repeatBreederAlerts.length;
      final lowFeed = alerts.lowFeedStock;
      final lowMeds = alerts.lowMedicalStock;
      final expMeds = alerts.expiringMedicines;

      // Section 1: Daily Farm Operations
      final List<_MobileMenuItemData> operationItems = [];

      // 1.1 Cattle Herd
      if (isModVisible(PermissionModules.cow) &&
          hasAnyAccess(PermissionModules.cow, [
            PermissionSubModules.cowList,
            PermissionSubModules.shedTransfer,
          ])) {
        operationItems.add(
          _MobileMenuItemData(
            title: 'Cattle Herd',
            subtitle: 'Herd list, ear tags & add',
            icon: PhosphorIconsRegular.cow,
            color: const Color(0xFF10B981),
            route: AppRoutes.cows,
            badge: cattleCount > 0 ? '$cattleCount Cattle' : null,
          ),
        );
      }

      // 1.1.5 Shed Cattle
      if (isModVisible(PermissionModules.shed) &&
          hasAnyAccess(PermissionModules.shed, [
            PermissionSubModules.shedList,
            PermissionSubModules.shedTransfer,
          ])) {
        operationItems.add(
          _MobileMenuItemData(
            title: 'Shed Cattle',
            subtitle: 'Shed-wise herd distribution',
            icon: PhosphorIconsRegular.warehouse,
            color: const Color(0xFF0D9488),
            route: AppRoutes.shedCows,
            badge: 'SHEDS',
          ),
        );
      }

      // 1.2 Milk Production
      if (isModVisible(PermissionModules.milkMgmt) &&
          hasAnyAccess(PermissionModules.milkMgmt, [
            PermissionSubModules.milkProduction,
            PermissionSubModules.milkDistribution,
          ])) {
        operationItems.add(
          _MobileMenuItemData(
            title: 'Milk Production',
            subtitle: 'Daily yields & distribution',
            icon: PhosphorIconsRegular.dropHalfBottom,
            color: const Color(0xFFF59E0B),
            route: AppRoutes.milk,
            badge: milkProduced > 0 ? '${milkProduced.toStringAsFixed(1)}L Today' : 'LIVE',
          ),
        );
      }

      // 1.3 Cattle Treatment
      if (isModVisible(PermissionModules.treatment) &&
          hasAnyAccess(PermissionModules.treatment, [
            PermissionSubModules.treatmentList,
            PermissionSubModules.doseSchedule,
          ])) {
        operationItems.add(
          _MobileMenuItemData(
            title: 'Cattle Treatment',
            subtitle: 'Prescriptions & vet triage',
            icon: PhosphorIconsRegular.firstAidKit,
            color: const Color(0xFFEF4444),
            route: AppRoutes.treatments,
            badge: criticalCases > 0
                ? '$criticalCases Critical'
                : (treatmentDoses > 0 ? '$treatmentDoses Due' : 'DOSES'),
          ),
        );
      }

      // 1.4 Heat Monitoring
      if (isModVisible(PermissionModules.cowHeat) &&
          hasAnyAccess(PermissionModules.cowHeat, [PermissionSubModules.heatList])) {
        operationItems.add(
          _MobileMenuItemData(
            title: 'Heat Monitoring',
            subtitle: 'Estrus cycles & detection',
            icon: PhosphorIconsRegular.fire,
            color: const Color(0xFFF97316),
            route: AppRoutes.heats,
            badge: repeatHeats > 0
                ? '$repeatHeats Repeat'
                : (activeHeats > 0 ? '$activeHeats In Heat' : 'ESTRUS'),
          ),
        );
      }

      // 1.5 Mating & Breeding
      if (isModVisible(PermissionModules.cowMating) &&
          hasAnyAccess(PermissionModules.cowMating, [PermissionSubModules.matingList])) {
        operationItems.add(
          _MobileMenuItemData(
            title: 'Mating & Breeding',
            subtitle: 'AI insemination & PD check',
            icon: PhosphorIconsRegular.heartStraight,
            color: const Color(0xFFEC4899),
            route: AppRoutes.matings,
            badge: pendingPDs > 0
                ? '$pendingPDs PD Due'
                : (repeatBreeders > 0 ? '$repeatBreeders Repeat' : 'AI/PD'),
          ),
        );
      }

      // Section 2: Farm Stock & Inventory (Master Catalogs like Barn Sheds belong in Master management)
      final List<_MobileMenuItemData> stockItems = [];

      // 2.1 Feed Transactions
      if (isModVisible(PermissionModules.feedStock) &&
          hasAccess(PermissionModules.feedStock, PermissionSubModules.stockTransaction)) {
        stockItems.add(
          _MobileMenuItemData(
            title: 'Feed Transactions',
            subtitle: 'Fodder stock inward/outward',
            icon: PhosphorIconsRegular.arrowsLeftRight,
            color: const Color(0xFF06B6D4),
            route: AppRoutes.feedTransactions,
            badge: lowFeed > 0 ? '$lowFeed Low' : 'FEEDS',
          ),
        );
      }

      // 2.2 Medical Stock
      if (isModVisible(PermissionModules.medicalStock) &&
          hasAnyAccess(PermissionModules.medicalStock, [
            PermissionSubModules.medicalItems,
            PermissionSubModules.stockTransaction,
          ])) {
        final totalMedAlerts = lowMeds + expMeds;
        stockItems.add(
          _MobileMenuItemData(
            title: 'Medical Stock',
            subtitle: 'Pharmacy, inward & expiry',
            icon: PhosphorIconsRegular.pill,
            color: const Color(0xFF8B5CF6),
            route: AppRoutes.medicalStock,
            badge: totalMedAlerts > 0 ? '$totalMedAlerts Alerts' : 'FEFO',
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (operationItems.isNotEmpty) ...[
            _buildCategoryHeader(
              icon: PhosphorIconsRegular.cow,
              title: 'Daily Farm Operations',
              count: operationItems.length,
              isDark: isDark,
            ),
            const SizedBox(height: 10),
            _buildMenuGrid(operationItems, isDark),
            const SizedBox(height: 18),
          ],

          if (stockItems.isNotEmpty) ...[
            _buildCategoryHeader(
              icon: PhosphorIconsRegular.package,
              title: 'Inventory & Stock',
              count: stockItems.length,
              isDark: isDark,
            ),
            const SizedBox(height: 10),
            _buildMenuGrid(stockItems, isDark),
            const SizedBox(height: 18),
          ],
        ],
      );
    });
  }

  Widget _buildCategoryHeader({
    required IconData icon,
    required String title,
    required int count,
    required bool isDark,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: AppColors.primary,
            ),
            const SizedBox(width: 7),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count items',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuGrid(List<_MobileMenuItemData> items, bool isDark) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.48,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return _MobileMenuItemTile(
          data: item,
          isDark: isDark,
          onTap: () => Get.toNamed(item.route),
        );
      },
    );
  }



}

// -------------------------------------------------------------
// HELPER MODELS & WIDGETS
// -------------------------------------------------------------
class _MobileHeroButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _MobileHeroButton({
    required this.icon,
    required this.label,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
        decoration: BoxDecoration(
          color: isPrimary ? Colors.white : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isPrimary ? Colors.white : Colors.white.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: isPrimary ? const Color(0xFF1B432A) : Colors.white,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: isPrimary ? const Color(0xFF1B432A) : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyMetricCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final Color accentColor;
  final Color bgColor;
  final Color borderColor;
  final bool isDark;
  final VoidCallback onTap;

  const _DailyMetricCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accentColor,
    required this.bgColor,
    required this.borderColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? borderColor.withValues(alpha: 0.3) : borderColor,
            width: 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 14, color: accentColor),
                    const SizedBox(width: 5),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                      ),
                    ),
                  ],
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 10,
                  color: accentColor.withValues(alpha: 0.7),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileMenuItemData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String route;
  final String? badge;

  _MobileMenuItemData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.route,
    this.badge,
  });
}


class _MobileMenuItemTile extends StatelessWidget {
  final _MobileMenuItemData data;
  final bool isDark;
  final VoidCallback onTap;

  const _MobileMenuItemTile({
    required this.data,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badge = data.badge;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.025),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: data.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(data.icon, size: 18, color: data.color),
                ),
                if (badge != null && badge.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: data.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: data.color.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: data.color,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  data.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

