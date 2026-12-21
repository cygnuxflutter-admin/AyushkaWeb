import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:ayushka/app/core/utils/responsive_layout.dart';
import 'package:ayushka/app/core/values/app_colors.dart';
import 'package:ayushka/app/core/values/app_constants.dart';
import 'package:ayushka/app/core/widgets/global_gaushala_selector.dart';
import 'package:ayushka/app/core/widgets/header_user_profile_badge.dart';
import 'package:ayushka/app/modules/dashboard/widgets/mobile_drawer.dart';
import 'package:ayushka/app/modules/dashboard/widgets/web_sidebar.dart';
import 'package:ayushka/app/modules/notification/widgets/notification_bell_widget.dart';
import 'package:ayushka/app/routes/app_routes.dart';
import '../controllers/milk_summary_controller.dart';
import 'widgets/milk_date_range_selector_widget.dart';
import 'widgets/milk_matrix_metric_cards.dart';
import 'widgets/milk_matrix_table_widget.dart';

/// Standalone Full-Screen Responsive Dashboard for "Milk Summary (Filtered)"
class MilkSummaryScreen extends GetView<MilkSummaryController> {
  const MilkSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobileBuilder: (context) => _buildMobileScaffold(context),
      tabletBuilder: (context) => _buildTabletScaffold(context),
      desktopBuilder: (context) => _buildDesktopScaffold(context),
    );
  }

  // ===========================================================================
  // DESKTOP SCAFFOLD
  // ===========================================================================
  Widget _buildDesktopScaffold(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Sidebar
          Obx(
            () => WebSidebar(
              isCollapsed: controller.isSidebarCollapsed.value,
              onToggle: controller.toggleSidebar,
              currentUser: controller.currentUser,
              onLogout: controller.logout,
            ),
          ),

          // Main Screen
          Expanded(
            child: Column(
              children: [
                _buildDesktopHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(28.0),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Breadcrumbs & Navigation Bar
                            _buildBreadcrumbsBar(context),
                            const SizedBox(height: 18),

                            // KPI Metric Cards
                            MilkMatrixMetricCards(controller: controller),
                            const SizedBox(height: 18),

                            // Date Range Picker, Presets, Search & Excel Download
                            MilkDateRangeSelectorWidget(controller: controller),
                            const SizedBox(height: 18),

                            // Multi-Level 2-Tier Sticky Table
                            SizedBox(
                              height: 640,
                              child: MilkMatrixTableWidget(controller: controller),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TABLET SCAFFOLD
  // ===========================================================================
  Widget _buildTabletScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Milk Summary (Filtered)'),
        actions: [
          const NotificationBellWidget(),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: controller.fetchMatrixData,
          ),
        ],
      ),
      drawer: MobileDrawer(
        currentUser: controller.currentUser,
        onLogout: controller.logout,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MilkMatrixMetricCards(controller: controller),
            const SizedBox(height: 16),
            MilkDateRangeSelectorWidget(controller: controller),
            const SizedBox(height: 16),
            SizedBox(
              height: 580,
              child: MilkMatrixTableWidget(controller: controller),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // MOBILE SCAFFOLD
  // ===========================================================================
  Widget _buildMobileScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Milk Summary'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: controller.fetchMatrixData,
          ),
        ],
      ),
      drawer: MobileDrawer(
        currentUser: controller.currentUser,
        onLogout: controller.logout,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MilkMatrixMetricCards(controller: controller),
            const SizedBox(height: 14),
            MilkDateRangeSelectorWidget(controller: controller),
            const SizedBox(height: 14),
            SizedBox(
              height: 520,
              child: MilkMatrixTableWidget(controller: controller),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // DESKTOP TOP HEADER
  // ===========================================================================
  Widget _buildDesktopHeader(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Screen Title & Description
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    PhosphorIconsRegular.table,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Milk Summary (Filtered)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Two-Tier Production Matrix, Cow Yield Trends & Client-Side Excel Export',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Header Right: Gaushala Selector, Notification Bell, User Profile
          Row(
            children: [
              const GlobalGaushalaSelector(),
              const SizedBox(width: 10),
              const NotificationBellWidget(),
              const SizedBox(width: 12),
              HeaderUserProfileBadge(
                user: controller.currentUser,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // BREADCRUMBS BAR
  // ===========================================================================
  Widget _buildBreadcrumbsBar(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Breadcrumb Trail
        Row(
          children: [
            InkWell(
              onTap: () => Get.offNamed(AppRoutes.dashboard),
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  'Dashboard',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                  ),
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
            ),
            InkWell(
              onTap: () => Get.offNamed(AppRoutes.milk),
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  'Milk Management',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                  ),
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                'Milk Summary (Filtered)',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),

        // Quick Link back to Live Milk Daily Sheet
        TextButton.icon(
          onPressed: () => Get.offNamed(AppRoutes.milk),
          icon: const Icon(PhosphorIconsRegular.arrowSquareOut, size: 16),
          label: const Text(
            'Daily Milk Operations',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
