import 'dart:async';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../core/values/app_colors.dart';
import '../../core/values/app_constants.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_loader.dart';
import '../../core/widgets/custom_pagination.dart';
import '../../core/widgets/custom_shimmer.dart';
import '../../core/widgets/mobile_list_bottom_loader.dart';
import '../../core/widgets/global_gaushala_selector.dart';
import '../../core/widgets/header_user_profile_badge.dart';
import '../../data/models/cow_model.dart';
import '../../routes/app_routes.dart';
import '../dashboard/widgets/mobile_drawer.dart';
import '../dashboard/widgets/web_sidebar.dart';
import '../notification/widgets/notification_bell_widget.dart';
import 'cow_controller.dart';
import 'models/cow_table_column.dart';
import 'widgets/download_progress_banner.dart';

/// Screen for managing cattle records (Herd & Cattle list).
class CowScreen extends GetView<CowController> {
  const CowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobileBuilder: (context) => _buildMobileScaffold(context),
      tabletBuilder: (context) => _buildTabletScaffold(context),
      desktopBuilder: (context) => _buildDesktopScaffold(context),
    );
  }

  // ---------------------------------------------------------------------------
  // DESKTOP SCAFFOLD
  // ---------------------------------------------------------------------------
  Widget _buildDesktopScaffold(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          Obx(
            () => WebSidebar(
              isCollapsed: controller.isSidebarCollapsed.value,
              onToggle: controller.toggleSidebar,
              currentUser: controller.currentUser.value,
              onLogout: controller.logout,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _buildDesktopHeader(context),
                Expanded(
                  child: Stack(
                    children: [
                      SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildBreadcrumbAndActionBar(context),
                                const SizedBox(height: 20),
                                _buildMetricCards(context),
                                const SizedBox(height: 24),
                                _buildCowsTableCard(context),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 16,
                        right: 28,
                        child: DownloadProgressBanner(controller: controller),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TABLET SCAFFOLD
  // ---------------------------------------------------------------------------
  Widget _buildTabletScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Herd & Cattle'),
        actions: [
          const NotificationBellWidget(),
          Obx(() {
            final isBusy = controller.isRefreshing.value || controller.isLoading.value;
            return IconButton(
              icon: isBusy
                  ? const CustomInlineLoader(size: 18, strokeWidth: 2)
                  : const Icon(Icons.refresh_rounded),
              tooltip: isBusy ? 'Refreshing...' : 'Refresh Herd',
              onPressed: isBusy ? null : controller.refreshCows,
            );
          }),
          if (controller.canTransferShed)
            IconButton(
              icon: const Icon(PhosphorIconsRegular.arrowsLeftRight),
              tooltip: 'Transfer Shed',
              onPressed: () => controller.openShedTransferDialog(context),
            ),
          IconButton(
            icon: const Icon(PhosphorIconsRegular.fileArrowUp),
            tooltip: 'Import Excel (.xlsx)',
            onPressed: () => controller.pickAndUploadExcel(context),
          ),
          PopupMenuButton<String>(
            tooltip: 'More Actions',
            icon: const Icon(PhosphorIconsRegular.dotsThreeVertical),
            onSelected: (val) {
              if (val == 'download_template') {
                if (!controller.isDownloadingTemplate.value) {
                  controller.downloadTemplate();
                }
              } else if (val == 'transfer_history') {
                controller.openShedTransferHistoryDialog(context);
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'download_template',
                child: Row(
                  children: [
                    const Icon(PhosphorIconsRegular.fileArrowDown, size: 18),
                    const SizedBox(width: 10),
                    const Text('Download Template'),
                  ],
                ),
              ),
              if (controller.canViewShedTransferHistory)
                PopupMenuItem(
                  value: 'transfer_history',
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsRegular.clockCounterClockwise, size: 18),
                      const SizedBox(width: 10),
                      const Text('Transfer History'),
                    ],
                  ),
                ),
            ],
          ),
          if (controller.canAddCow)
            IconButton(
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Register Cow',
              onPressed: controller.goToAddCow,
            ),
        ],
      ),
      drawer: Obx(
        () => MobileDrawer(
          currentUser: controller.currentUser.value,
          onLogout: controller.logout,
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                _buildMetricCards(context, isCompact: true),
                const SizedBox(height: 16),
                _buildSearchAndFiltersMobile(context),
                const SizedBox(height: 16),
                _buildCowsListCards(context),
              ],
            ),
          ),
          Positioned(
            top: 10,
            right: 16,
            left: 16,
            child: Center(
              child: DownloadProgressBanner(controller: controller),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MOBILE SCAFFOLD
  // ---------------------------------------------------------------------------
  Widget _buildMobileScaffold(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Herd & Cattle'),
          actions: [
            const NotificationBellWidget(),
            Obx(() {
              final isBusy = controller.isRefreshing.value || controller.isLoading.value;
              return IconButton(
                icon: isBusy
                    ? const CustomInlineLoader(size: 18, strokeWidth: 2)
                    : const Icon(Icons.refresh_rounded),
                tooltip: isBusy ? 'Refreshing...' : 'Refresh',
                onPressed: isBusy ? null : controller.refreshCows,
              );
            }),
            PopupMenuButton<String>(
              tooltip: 'Actions',
              icon: const Icon(PhosphorIconsRegular.dotsThreeVertical),
              onSelected: (val) {
                if (val == 'transfer_shed') {
                  controller.openShedTransferDialog(context);
                } else if (val == 'import_excel') {
                  controller.pickAndUploadExcel(context);
                } else if (val == 'download_template') {
                  if (!controller.isDownloadingTemplate.value) {
                    controller.downloadTemplate();
                  }
                } else if (val == 'transfer_history') {
                  controller.openShedTransferHistoryDialog(context);
                }
              },
              itemBuilder: (ctx) => [
                if (controller.canTransferShed)
                  PopupMenuItem(
                    value: 'transfer_shed',
                    child: Row(
                      children: [
                        const Icon(PhosphorIconsRegular.arrowsLeftRight, size: 18, color: AppColors.primary),
                        const SizedBox(width: 10),
                        const Text('Transfer Shed'),
                      ],
                    ),
                  ),
                PopupMenuItem(
                  value: 'import_excel',
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsRegular.fileArrowUp, size: 18, color: AppColors.primary),
                      const SizedBox(width: 10),
                      const Text('Import Excel (.xlsx)'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'download_template',
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsRegular.fileArrowDown, size: 18),
                      const SizedBox(width: 10),
                      const Text('Download Template'),
                    ],
                  ),
                ),
                if (controller.canViewShedTransferHistory)
                  PopupMenuItem(
                    value: 'transfer_history',
                    child: Row(
                      children: [
                        const Icon(PhosphorIconsRegular.clockCounterClockwise, size: 18),
                        const SizedBox(width: 10),
                        const Text('Transfer History'),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
        drawer: Obx(
          () => MobileDrawer(
            currentUser: controller.currentUser.value,
            onLogout: controller.logout,
          ),
        ),
      floatingActionButton: controller.canAddCow
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text('Register Cow', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: controller.goToAddCow,
            )
          : null,
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: controller.refreshCows,
            child: NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification scrollInfo) {
                if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
                  controller.loadMoreMobile();
                }
                return false;
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildMetricCards(context, isCompact: true),
                    const SizedBox(height: 14),
                    _buildSearchAndFiltersMobile(context),
                    const SizedBox(height: 16),
                    _buildCowsListCards(context),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 12,
            left: 12,
            child: Center(
              child: DownloadProgressBanner(controller: controller),
            ),
          ),
        ],
      ),
    ),
  );
}

  // ---------------------------------------------------------------------------
  // DESKTOP TOP HEADER
  // ---------------------------------------------------------------------------
  Widget _buildDesktopHeader(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 0.8,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
            children: [
              Obx(
                () => IconButton(
                  icon: Icon(
                    controller.isSidebarCollapsed.value
                        ? Icons.menu_open_rounded
                        : Icons.menu_rounded,
                    size: 22,
                  ),
                  tooltip: controller.isSidebarCollapsed.value
                      ? 'Expand Sidebar'
                      : 'Collapse Sidebar',
                  onPressed: controller.toggleSidebar,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'LIVESTOCK',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Flexible(
                child: Text(
                  'Herd & Cattle Management Station',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
              // Global Gaushala Selector in top header bar (Admin can switch; User sees assigned)
              const GlobalGaushalaSelector(),
              const SizedBox(width: 8),
              const NotificationBellWidget(),
              const SizedBox(width: 8),
              Obx(() {
                final isBusy = controller.isRefreshing.value || controller.isLoading.value;
                return IconButton(
                  icon: isBusy
                      ? const CustomInlineLoader(size: 18, strokeWidth: 2)
                      : const Icon(Icons.refresh_rounded, size: 20),
                  tooltip: isBusy ? 'Refreshing...' : 'Refresh Herd',
                  onPressed: isBusy ? null : controller.refreshCows,
                );
              }),
              const SizedBox(width: 8),
              Obx(() => HeaderUserProfileBadge(user: controller.currentUser.value)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BREADCRUMB & ACTION BAR
  // ---------------------------------------------------------------------------
  Widget _buildBreadcrumbAndActionBar(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isStackNeeded = constraints.maxWidth < 1180;

        final titleSection = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: InkWell(
                    mouseCursor: SystemMouseCursors.click,
                    onTap: () => Get.offNamed(AppRoutes.dashboard),
                    child: const Text(
                      'Dashboard',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded, size: 14, color: AppColors.textSecondaryLight),
                const SizedBox(width: 6),
                const Text(
                  'Herd & Cattle',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Herd & Cattle Registry',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Centralized cattle inventory, lineage, lactation stage & shed allocations.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondaryLight),
            ),
          ],
        );

        final actionButtons = Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: isStackNeeded ? WrapAlignment.start : WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (controller.canTransferShed)
              CustomButton(
                text: 'Transfer Shed',
                icon: PhosphorIconsRegular.arrowsLeftRight,
                variant: ButtonVariant.outlined,
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                onPressed: () => controller.openShedTransferDialog(context),
              ),
            CustomButton(
              text: 'Import Excel',
              icon: PhosphorIconsRegular.fileArrowUp,
              variant: ButtonVariant.outlined,
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              onPressed: () => controller.pickAndUploadExcel(context),
            ),
            CustomButton(
              text: 'Export Excel',
              icon: PhosphorIconsRegular.fileArrowDown,
              variant: ButtonVariant.outlined,
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              onPressed: () => controller.openExcelExportDialog(context),
            ),
            _HeaderMoreMenu(
              controller: controller,
              isDark: isDark,
            ),
            if (controller.canAddCow)
              CustomButton(
                text: 'Register New Cow',
                icon: Icons.add_rounded,
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                onPressed: controller.goToAddCow,
              ),
          ],
        );

        if (isStackNeeded) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleSection,
              const SizedBox(height: 16),
              actionButtons,
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: titleSection),
            const SizedBox(width: 16),
            actionButtons,
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SUMMARY METRICS CARDS
  // ---------------------------------------------------------------------------
  Widget _buildMetricCards(BuildContext context, {bool isCompact = false}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Obx(() {
      final counts = controller.counts.value;
      final totalCattle = counts.total > 0 ? counts.total : controller.cows.length;
      final femaleCattle = counts.female > 0 ? counts.female : controller.cows.where((c) => c.isFemale).length;
      final maleCattle = counts.male > 0 ? counts.male : controller.cows.where((c) => !c.isFemale).length;

      final selectedGaushalaName = controller.activeGaushalaName;

      if (isCompact) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isVeryNarrow = constraints.maxWidth < 420;
            if (isVeryNarrow) {
              return Column(
                children: [
                  _buildMetricTile(
                    context,
                    title: 'Total Herd',
                    value: '$totalCattle',
                    subtitle: 'Active Registered Cattle',
                    icon: PhosphorIconsRegular.cow,
                    color: AppColors.primary,
                    isDark: isDark,
                    isCompact: true,
                    onTap: () => controller.selectedGenderFilter.value = 'all',
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          context,
                          title: 'Female (Cows)',
                          value: '$femaleCattle',
                          icon: PhosphorIconsRegular.genderFemale,
                          color: const Color(0xFF2E7D32),
                          isDark: isDark,
                          isCompact: true,
                          onTap: () => controller.selectedGenderFilter.value = 'female',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMetricTile(
                          context,
                          title: 'Male (Bulls)',
                          value: '$maleCattle',
                          icon: PhosphorIconsRegular.genderMale,
                          color: Colors.blue.shade700,
                          isDark: isDark,
                          isCompact: true,
                          onTap: () => controller.selectedGenderFilter.value = 'male',
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    context,
                    title: 'Total Herd',
                    value: '$totalCattle',
                    icon: PhosphorIconsRegular.cow,
                    color: AppColors.primary,
                    isDark: isDark,
                    isCompact: true,
                    onTap: () => controller.selectedGenderFilter.value = 'all',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    context,
                    title: 'Female (Cows)',
                    value: '$femaleCattle',
                    icon: PhosphorIconsRegular.genderFemale,
                    color: const Color(0xFF2E7D32),
                    isDark: isDark,
                    isCompact: true,
                    onTap: () => controller.selectedGenderFilter.value = 'female',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    context,
                    title: 'Male (Bulls)',
                    value: '$maleCattle',
                    icon: PhosphorIconsRegular.genderMale,
                    color: Colors.blue.shade700,
                    isDark: isDark,
                    isCompact: true,
                    onTap: () => controller.selectedGenderFilter.value = 'male',
                  ),
                ),
              ],
            );
          },
        );
      }

      return LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 950;
          if (isNarrow) {
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        context,
                        title: 'Total Cattle',
                        value: '$totalCattle',
                        subtitle: 'Active Registered Herd',
                        icon: PhosphorIconsRegular.cow,
                        color: AppColors.primary,
                        isDark: isDark,
                        onTap: () => controller.selectedGenderFilter.value = 'all',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildMetricTile(
                        context,
                        title: 'Female (Cows)',
                        value: '$femaleCattle',
                        subtitle: 'Milking / Dry / Heifers',
                        icon: PhosphorIconsRegular.genderFemale,
                        color: const Color(0xFF2E7D32),
                        isDark: isDark,
                        onTap: () => controller.selectedGenderFilter.value = 'female',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        context,
                        title: 'Male (Bulls)',
                        value: '$maleCattle',
                        subtitle: 'Bulls / Sires / Calves',
                        icon: PhosphorIconsRegular.genderMale,
                        color: Colors.blue.shade700,
                        isDark: isDark,
                        onTap: () => controller.selectedGenderFilter.value = 'male',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildMetricTile(
                        context,
                        title: 'Active Gaushala',
                        value: selectedGaushalaName,
                        subtitle: 'Selected Station',
                        icon: PhosphorIconsRegular.buildings,
                        color: const Color(0xFFD97706),
                        isDark: isDark,
                        isValueTextSmall: true,
                      ),
                    ),
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'Total Cattle',
                  value: '$totalCattle',
                  subtitle: 'Active Registered Herd',
                  icon: PhosphorIconsRegular.cow,
                  color: AppColors.primary,
                  isDark: isDark,
                  onTap: () => controller.selectedGenderFilter.value = 'all',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'Female (Cows)',
                  value: '$femaleCattle',
                  subtitle: 'Milking / Dry / Heifers',
                  icon: PhosphorIconsRegular.genderFemale,
                  color: const Color(0xFF2E7D32),
                  isDark: isDark,
                  onTap: () => controller.selectedGenderFilter.value = 'female',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'Male (Bulls)',
                  value: '$maleCattle',
                  subtitle: 'Bulls / Sires / Calves',
                  icon: PhosphorIconsRegular.genderMale,
                  color: Colors.blue.shade700,
                  isDark: isDark,
                  onTap: () => controller.selectedGenderFilter.value = 'male',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'Active Gaushala',
                  value: selectedGaushalaName,
                  subtitle: 'Selected Station',
                  icon: PhosphorIconsRegular.buildings,
                  color: const Color(0xFFD97706),
                  isDark: isDark,
                  isValueTextSmall: true,
                ),
              ),
            ],
          );
        },
      );
    });
  }

  Widget _buildMetricTile(
    BuildContext context, {
    required String title,
    required String value,
    String? subtitle,
    required IconData icon,
    required Color color,
    required bool isDark,
    bool isValueTextSmall = false,
    bool isCompact = false,
    VoidCallback? onTap,
  }) {
    return _HoverableMetricTile(
      title: title,
      value: value,
      subtitle: subtitle,
      icon: icon,
      color: color,
      isDark: isDark,
      isValueTextSmall: isValueTextSmall,
      isCompact: isCompact,
      onTap: onTap,
    );
  }

  // ---------------------------------------------------------------------------
  // DESKTOP COWS TABLE CARD (24 Columns Cattle Registry + Pagination [5..500])
  // ---------------------------------------------------------------------------
  Widget _buildCowsTableCard(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Search Bar, Cow Count, and Download Button Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: TextField(
                      controller: controller.searchController,
                      onChanged: (val) => controller.searchQuery.value = val,
                      decoration: InputDecoration(
                        hintText: 'Search cows by name, tag, or RFID...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        suffixIcon: Obx(
                          () => controller.searchQuery.value.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 16),
                                  onPressed: controller.clearSearch,
                                )
                              : const SizedBox.shrink(),
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Cattle Count Badge
                Obx(
                  () => Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      ),
                    ),
                    child: Text(
                      '${controller.filteredCows.length} cows',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Download Excel Preview Button
                CustomButton(
                  text: 'Download',
                  icon: Icons.download_rounded,
                  variant: ButtonVariant.outlined,
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  onPressed: () => controller.openExcelExportDialog(context),
                ),
              ],
            ),
          ),

          // 2. Filter Pills Bar & Columns Button
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Obx(() {
              final activeStatus = controller.selectedStatusFilter.value;
              final activeBreed = controller.selectedBreedFilter.value;
              final activeShed = controller.selectedShedFilter.value;
              final activeMilking = controller.selectedMilkingFilter.value;
              final activePregnancy = controller.selectedPregnancyFilter.value;
              final isSortActive = controller.activeTableSortColumn.value != null;

              final hasFilters = activeStatus != 'all' ||
                  activeBreed != 'all' ||
                  activeShed != 'all' ||
                  activeMilking != 'all' ||
                  activePregnancy != 'all';

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                PhosphorIconsRegular.funnel,
                                size: 16,
                                color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Filters',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),

                          // Status Filter
                          _buildFilterPill(
                            label: 'Status',
                            currentValue: activeStatus,
                            items: const [
                              PopupMenuItem(value: 'all', child: Text('All Statuses')),
                              PopupMenuItem(value: 'active', child: Text('Active')),
                              PopupMenuItem(value: 'inactive', child: Text('Inactive')),
                              PopupMenuItem(value: 'died', child: Text('Died')),
                              PopupMenuItem(value: 'deleted', child: Text('Deleted')),
                            ],
                            onSelected: (val) => controller.selectedStatusFilter.value = val,
                            isDark: isDark,
                          ),
                          const SizedBox(width: 8),

                          // Gaushala Filter (if allowed)
                          if (controller.canChangeGaushala) ...[
                            _buildFilterPill(
                              label: 'Gaushala',
                              currentValue: controller.selectedGaushalaName,
                              items: [
                                ...controller.gaushalas.map(
                                  (g) => PopupMenuItem(value: g.id, child: Text(g.gaushalaName)),
                                ),
                              ],
                              onSelected: (val) => controller.setGaushala(val),
                              isDark: isDark,
                            ),
                            const SizedBox(width: 8),
                          ],

                          // Breed Filter
                          _buildFilterPill(
                            label: 'Breed',
                            currentValue: activeBreed,
                            items: [
                              const PopupMenuItem(value: 'all', child: Text('All Breeds')),
                              ...controller.availableBreeds.map(
                                (b) => PopupMenuItem(value: b, child: Text(b)),
                              ),
                            ],
                            onSelected: (val) => controller.selectedBreedFilter.value = val,
                            isDark: isDark,
                          ),
                          const SizedBox(width: 8),

                          // Shed Filter
                          _buildFilterPill(
                            label: 'Shed',
                            currentValue: activeShed,
                            items: [
                              const PopupMenuItem(value: 'all', child: Text('All Sheds')),
                              ...controller.availableSheds.map(
                                (s) => PopupMenuItem(value: s, child: Text(s)),
                              ),
                            ],
                            onSelected: (val) => controller.selectedShedFilter.value = val,
                            isDark: isDark,
                          ),
                          const SizedBox(width: 8),

                          // Milking Filter
                          _buildFilterPill(
                            label: 'Milking',
                            currentValue: activeMilking == 'true'
                                ? 'Milking'
                                : (activeMilking == 'false' ? 'Non-Milking' : 'all'),
                            items: const [
                              PopupMenuItem(value: 'all', child: Text('All')),
                              PopupMenuItem(value: 'true', child: Text('Milking')),
                              PopupMenuItem(value: 'false', child: Text('Non-Milking')),
                            ],
                            onSelected: (val) => controller.setMilkingFilter(val),
                            isDark: isDark,
                          ),
                          const SizedBox(width: 8),

                          // Pregnancy Filter
                          _buildFilterPill(
                            label: 'Pregnancy',
                            currentValue: activePregnancy == 'true'
                                ? 'Pregnant'
                                : (activePregnancy == 'false' ? 'Non-Pregnant' : 'all'),
                            items: const [
                              PopupMenuItem(value: 'all', child: Text('All')),
                              PopupMenuItem(value: 'true', child: Text('Pregnant')),
                              PopupMenuItem(value: 'false', child: Text('Non-Pregnant')),
                            ],
                            onSelected: (val) => controller.setPregnancyFilter(val),
                            isDark: isDark,
                          ),

                          // Clear Filter Button
                          if (hasFilters) ...[
                            const SizedBox(width: 10),
                            InkWell(
                              onTap: () => controller.clearFilters(),
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.close_rounded, size: 14, color: Colors.redAccent),
                                    SizedBox(width: 4),
                                    Text(
                                      'Clear',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.redAccent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],

                          // Reset Sort Chip
                          if (isSortActive) ...[
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () {
                                controller.activeTableSortColumn.value = null;
                              },
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.sort_rounded,
                                      size: 13,
                                      color: isDark ? AppColors.primaryLight : AppColors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Reset Sort',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? AppColors.primaryLight : AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Columns (24/24) Picker Button
                  OutlinedButton.icon(
                    icon: const Icon(PhosphorIconsRegular.columns, size: 15),
                    label: Text(
                      'Columns (${controller.visibleTableColumns.length}/${CowTableColumn.values.length})',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      side: BorderSide(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _openColumnsDialog(context, isDark),
                  ),
                ],
              );
            }),
          ),

          const Divider(height: 1),

          // 3. Table Content or Empty or Loading
          Obx(() {
            if (controller.isLoading.value) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 40.0),
                child: Center(
                  child: CustomBrandedSpinner(message: 'Loading cattle registry records...'),
                ),
              );
            }

            final fullList = controller.sortedFilteredCows;
            if (fullList.isEmpty) {
              return _buildEmptyState(context, isDark);
            }

            if (controller.isChangingPageSize.value) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(
                    height: 320,
                    child: Center(
                      child: CustomBrandedSpinner(message: 'Loading cattle registry records...'),
                    ),
                  ),
                  const Divider(height: 1),
                  CustomPagination(
                    totalItems: fullList.length,
                    currentPage: controller.currentPage.value,
                    rowsPerPage: controller.rowsPerPage.value,
                    rowsPerPageOptions: const [5, 10, 20, 50, 100, 200, 500],
                    onPageChanged: controller.setPage,
                    onRowsPerPageChanged: controller.setRowsPerPage,
                  ),
                ],
              );
            }

            final visibleCols = CowTableColumn.values
                .where((c) => controller.visibleTableColumns.contains(c))
                .toList();
            final double scrollableTableWidth =
                50.0 + visibleCols.fold<double>(0.0, (sum, col) => sum + col.defaultWidth);

            final paginatedList = controller.paginatedCows;
            final pageStartIndex =
                (controller.currentPage.value - 1) * controller.rowsPerPage.value;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Horizontally Scrollable Columns with Leading '#' Index
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: scrollableTableWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Table Header Row for '#' and 24 columns
                              Container(
                                height: 48,
                                color: isDark
                                    ? AppColors.surfaceDark.withValues(alpha: 0.6)
                                    : const Color(0xFFF9FAFB),
                                child: Row(
                                  children: [
                                    // 0. '#' Serial Number column (standard across all modules)
                                    SizedBox(
                                      width: 50,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                                        child: Text(
                                          '#',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.8,
                                            color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                                          ),
                                        ),
                                      ),
                                    ),
                                    ...visibleCols.map((col) => _buildTableHeaderColCell(col, isDark)),
                                  ],
                                ),
                              ),
                              // Table Data Rows
                              ...paginatedList.asMap().entries.map((entry) {
                                final index = pageStartIndex + entry.key;
                                final cow = entry.value;
                                return _HoverableCowTableRow(
                                  key: ValueKey(
                                      '${cow.id}_${cow.isActive}_${cow.sendDiedDate}_${cow.isDeleted}_${cow.isDied}'),
                                  index: index,
                                  cow: cow,
                                  isDark: isDark,
                                  visibleColumns: controller.visibleTableColumns.toSet(),
                                  controller: controller,
                                  onView: () => controller.openCowDetailsDialog(context, cow),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 2. STATIC PINNED ACTIONS COLUMN (Always visible without scrolling!)
                    Container(
                      width: 115,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.cardDark : AppColors.cardLight,
                        border: Border(
                          left: BorderSide(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                            width: 1.0,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
                            offset: const Offset(-3, 0),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header: "ACTIONS"
                          Container(
                            height: 48,
                            color: isDark
                                ? AppColors.surfaceDark.withValues(alpha: 0.6)
                                : const Color(0xFFF9FAFB),
                            alignment: Alignment.center,
                            child: Text(
                              'ACTIONS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6,
                                color: isDark
                                    ? AppColors.textMutedDark
                                    : AppColors.textMutedLight,
                              ),
                            ),
                          ),
                          // Pinned action buttons per row (View, Edit, More)
                          ...paginatedList.asMap().entries.map((entry) {
                            final index = pageStartIndex + entry.key;
                            final cow = entry.value;
                            return _PinnedActionCell(
                              key: ValueKey('action_${cow.id}'),
                              index: index,
                              cow: cow,
                              isDark: isDark,
                                controller: controller,
                                canEdit: controller.canEditCow,
                                canDelete: controller.canDeleteCow,
                                canTransferShed: controller.canTransferShed,
                                canViewShedTransferHistory: controller.canViewShedTransferHistory,
                                canAddMating: controller.canAddMating,
                                onView: () => controller.openCowDetailsDialog(context, cow),
                                onEdit: () => controller.goToEditCow(cow),
                                onTransferShed: () =>
                                    controller.openShedTransferDialog(context, cow: cow),
                                onViewHistory: () =>
                                    controller.openShedTransferHistoryDialog(context, cow: cow),
                                onAddPregnancy: () =>
                                    controller.openDirectPregnancyDialog(context, cow: cow),
                                onRecordDelivery: () =>
                                    controller.openDirectCalvingDialog(context, cow: cow),
                                onToggleStatus: () => controller.confirmToggleCowStatus(context, cow),
                                onMarkDied: () => controller.showMarkDiedDialog(context, cow),
                                onDelete: () => controller.confirmDeleteCow(context, cow),
                              );
                            }),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 1),
                // Bottom Pagination Bar ([5, 10, 20, 50, 100, 200, 500])
                CustomPagination(
                  totalItems: fullList.length,
                  currentPage: controller.currentPage.value,
                  rowsPerPage: controller.rowsPerPage.value,
                  rowsPerPageOptions: const [5, 10, 20, 50, 100, 200, 500],
                  onPageChanged: controller.setPage,
                  onRowsPerPageChanged: controller.setRowsPerPage,
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  /// Columns customize dialog
  void _openColumnsDialog(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          title: Row(
            children: [
              const Icon(PhosphorIconsRegular.columns, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Obx(
                  () => Text(
                    'Customize Columns (${controller.visibleTableColumns.length}/${CowTableColumn.values.length})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            height: 400,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.select_all_rounded, size: 16),
                      label: const Text('Show All', style: TextStyle(fontSize: 12)),
                      onPressed: () => controller.resetTableColumns(),
                    ),
                    Flexible(
                      child: Text(
                        'At least 1 column must stay visible',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 12),
                Expanded(
                  child: Obx(() {
                    final visibleSet = controller.visibleTableColumns.toSet();
                    return ListView(
                      children: CowTableColumn.values.map((col) {
                        final isSelected = visibleSet.contains(col);
                        return CheckboxListTile(
                          value: isSelected,
                          dense: true,
                          activeColor: AppColors.primary,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            col.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                          ),
                          subtitle: Text(
                            col.exportLabel,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                            ),
                          ),
                          onChanged: (val) => controller.toggleTableColumn(col),
                        );
                      }).toList(),
                    );
                  }),
                ),
              ],
            ),
          ),
          actions: [
            CustomButton(
              text: 'Done',
              height: 38,
              width: 100,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        );
      },
    );
  }

  /// Clickable table header cell with sort indicator
  Widget _buildTableHeaderColCell(CowTableColumn col, bool isDark) {
    return Obx(() {
      final isSorted = controller.activeTableSortColumn.value == col;
      final isAsc = controller.isTableSortAscending.value;

      return InkWell(
        onTap: () => controller.sortTableBy(col),
        hoverColor: AppColors.primary.withValues(alpha: 0.1),
        child: Container(
          width: col.defaultWidth,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  col.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                    color: isSorted
                        ? (isDark ? AppColors.primaryLight : AppColors.primary)
                        : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isSorted
                    ? (isAsc ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                    : Icons.unfold_more_rounded,
                size: 13,
                color: isSorted
                    ? (isDark ? AppColors.primaryLight : AppColors.primary)
                    : (isDark ? Colors.white24 : Colors.black26),
              ),
            ],
          ),
        ),
      );
    });
  }

  /// Filter pill dropdown button
  Widget _buildFilterPill({
    required String label,
    required String currentValue,
    required List<PopupMenuEntry<String>> items,
    required ValueChanged<String> onSelected,
    required bool isDark,
  }) {
    final isFiltered = currentValue != 'all';
    return PopupMenuButton<String>(
      tooltip: label,
      onSelected: onSelected,
      itemBuilder: (ctx) => items,
      offset: const Offset(0, 36),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isFiltered
              ? AppColors.primary.withValues(alpha: 0.1)
              : (isDark ? AppColors.surfaceDark : const Color(0xFFF3F4F6)),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isFiltered
                ? AppColors.primary.withValues(alpha: 0.1)
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isFiltered ? '$label: $currentValue' : label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isFiltered ? FontWeight.bold : FontWeight.w500,
                color: isFiltered
                    ? AppColors.primary
                    : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: isFiltered
                  ? AppColors.primary
                  : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
            ),
          ],
        ),
      ),
    );
  }

  /// Empty cattle state
  Widget _buildEmptyState(BuildContext context, bool isDark) {
    final isSearching = controller.searchQuery.value.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.all(60.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(PhosphorIconsRegular.cow, size: 36, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            isSearching
                ? 'No cattle match "${controller.searchQuery.value}"'
                : 'No cattle records match current filters',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Try clearing filters or modifying your search query.',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 18),
          CustomButton(
            text: 'Clear Filters',
            icon: Icons.filter_alt_off_rounded,
            variant: ButtonVariant.outlined,
            width: 160,
            height: 40,
            onPressed: () {
              controller.selectedStatusFilter.value = 'all';
              controller.selectedBreedFilter.value = 'all';
              controller.selectedShedFilter.value = 'all';
              controller.clearFilters();
              controller.searchQuery.value = '';
              controller.searchController.clear();
              controller.activeTableSortColumn.value = null;
            },
          ),
        ],
      ),
    );
  }


  // ---------------------------------------------------------------------------
  // GAUSHALA FILTER DROPDOWN
  // ---------------------------------------------------------------------------
  Widget _buildGaushalaFilterDropdown(BuildContext context, bool isDark, {bool isExpanded = false}) {
    return Obx(() {
      final list = controller.gaushalas.toList();
      final canChange = controller.canChangeGaushala;
      final selectedName = controller.selectedGaushalaName;

      // If user is Non-Admin, render fixed station chip
      if (!canChange) {
        return Tooltip(
          message: 'Assigned Gaushala: $selectedName (Fixed to your account)',
          child: Container(
            width: isExpanded ? double.infinity : 240,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8.5),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selectedName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  PhosphorIconsRegular.lockSimple,
                  size: 13,
                  color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                ),
              ],
            ),
          ),
        );
      }

      final items = list.map((g) => g.gaushalaName).toList();

      return SizedBox(
        width: isExpanded ? double.infinity : 240,
        child: DropdownSearch<String>(
          items: (filter, infiniteScrollProps) {
            if (filter.isEmpty) return items;
            return items
                .where((item) => item.toLowerCase().contains(filter.toLowerCase()))
                .toList();
          },
          selectedItem: selectedName,
          compareFn: (i1, i2) => i1 == i2,
          onSelected: (selected) {
            if (selected != null) {
              final match = controller.findGaushala(selected);
              if (match != null) {
                controller.setGaushala(match.id);
              }
            }
          },
          popupProps: PopupProps.menu(
            showSearchBox: items.length > 5,
            searchFieldProps: TextFieldProps(
              decoration: InputDecoration(
                hintText: 'Search gaushala...',
                prefixIcon: const Icon(Icons.search_rounded, size: 16),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
              ),
            ),
            menuProps: MenuProps(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
              ),
              backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
              elevation: 8,
            ),
            itemBuilder: (ctx, item, isDisabled, isSelected) {
              final isCurrent = item == selectedName;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                color: isCurrent
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : Colors.transparent,
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: isCurrent ? AppColors.primary : (isDark ? Colors.white70 : Colors.black54),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                          color: isCurrent
                              ? AppColors.primary
                              : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                        ),
                      ),
                    ),
                    if (isCurrent)
                      const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
                  ],
                ),
              );
            },
          ),
          dropdownBuilder: (context, selectedItem) {
            return Text(
              selectedItem ?? 'Select Gaushala',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            );
          },
          suffixProps: DropdownSuffixProps(
            dropdownButtonProps: DropdownButtonProps(
              iconClosed: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
              ),
            ),
          ),
          decoratorProps: DropDownDecoratorProps(
            baseStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8.5),
              filled: true,
              fillColor: isDark ? AppColors.surfaceDark : Theme.of(context).cardColor,
              prefixIcon: const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  width: 1.0,
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  // ---------------------------------------------------------------------------
  // GENDER FILTER TABS
  // ---------------------------------------------------------------------------
  Widget _buildGenderFilterTabs(BuildContext context, bool isDark) {
    return Obx(() {
      final selected = controller.selectedGenderFilter.value;

      return Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildGenderTabItem(
              label: 'All',
              isActive: selected == 'all',
              isDark: isDark,
              onTap: () => controller.setGenderFilter('all'),
            ),
            _buildGenderTabItem(
              label: '♀ Female',
              isActive: selected == 'female',
              isDark: isDark,
              onTap: () => controller.setGenderFilter('female'),
            ),
            _buildGenderTabItem(
              label: '♂ Male',
              isActive: selected == 'male',
              isDark: isDark,
              onTap: () => controller.setGenderFilter('male'),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildGenderTabItem({
    required String label,
    required bool isActive,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isActive
                ? (isDark ? AppColors.primary : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              color: isActive
                  ? (isDark ? Colors.white : AppColors.primary)
                  : (isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MOBILE SEARCH & FILTERS
  // ---------------------------------------------------------------------------
  Widget _buildSearchAndFiltersMobile(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        if (controller.canChangeGaushala) ...[
          _buildGaushalaFilterDropdown(context, isDark, isExpanded: true),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller.searchController,
                onChanged: (val) => controller.searchQuery.value = val,
                decoration: InputDecoration(
                  hintText: 'Search Tag ID, breed...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  suffixIcon: Obx(
                    () => controller.searchQuery.value.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 16),
                            onPressed: controller.clearSearch,
                          )
                        : const SizedBox.shrink(),
                  ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildGenderFilterTabs(context, isDark),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // MOBILE & TABLET CARDS LIST
  // ---------------------------------------------------------------------------
  Widget _buildCowsListCards(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      if (controller.isLoading.value) {
        return const CustomListShimmer(itemCount: 6);
      }

      final isMobile = ResponsiveLayout.isMobile(context);
      final list = isMobile ? controller.mobileCows : controller.paginatedCows;
      if (controller.filteredCows.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            children: [
              const Icon(PhosphorIconsRegular.cow, size: 40, color: AppColors.textMutedLight),
              const SizedBox(height: 12),
              const Text('No cattle records found.', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text('Try changing your filters or add a new cow.', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
            ],
          ),
        );
      }

      return Column(
        children: [
          ...list.map((cow) {
          return _HoverableListCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            cow.tagId,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (cow.calfName?.isNotEmpty == true) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              cow.calfName!,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _buildCowStatusBadge(
                          context: context,
                          cow: cow,
                          isDark: isDark,
                          isUpdatingStatus: controller.updatingStatusCowIds.contains(cow.id),
                          isUpdatingDied: controller.updatingDiedCowIds.contains(cow.id),
                          onToggleStatus: () => controller.confirmToggleCowStatus(context, cow),
                          onMarkDied: () => controller.showMarkDiedDialog(context, cow),
                          canEdit: cow.canEdit && controller.canEditCow,
                          isMobile: true,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: cow.isFemale
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFFE3F2FD),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            cow.isFemale ? '♀ Female' : '♂ Male',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: cow.isFemale ? AppColors.primary : Colors.blue.shade700,
                            ),
                          ),
                        ),
                        if (cow.isFemale) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: cow.isMilking
                                  ? (isDark ? const Color(0xFF0F3E2E) : const Color(0xFFDCFCE7))
                                  : (isDark ? AppColors.surfaceDark : const Color(0xFFF3F4F6)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              cow.isMilking ? 'Milking' : 'Non-Milking',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: cow.isMilking
                                    ? (isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D))
                                    : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: cow.isPregnant
                                  ? (isDark ? const Color(0xFF381B2B) : const Color(0xFFFFE4E6))
                                  : (isDark ? AppColors.surfaceDark : const Color(0xFFF3F4F6)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              cow.isPregnant ? 'Pregnant' : 'Non-Pregnant',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: cow.isPregnant
                                    ? (isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C))
                                    : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Breed', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                          Text(cow.breed?.breedName ?? 'Unspecified', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Type', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                          Text(cow.cowType?.typeName ?? 'Unspecified', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Shed', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                          Text(
                            cow.columnShed != '—' ? cow.columnShed : 'Unassigned',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        cow.gaushala?.gaushalaName ?? '',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(PhosphorIconsRegular.eye, size: 18),
                          tooltip: 'View Details',
                          onPressed: () => controller.openCowDetailsDialog(context, cow),
                        ),
                        if (cow.canEdit && controller.canEditCow)
                          IconButton(
                            icon: const Icon(PhosphorIconsRegular.pencilSimple, size: 18),
                            tooltip: 'Edit Cattle',
                            onPressed: () => controller.goToEditCow(cow),
                          ),
                        const SizedBox(width: 3),
                        _CowActionHoverMenu(
                          cow: cow,
                          isDark: isDark,
                          isRowHovered: false,
                          canEdit: cow.canEdit && controller.canEditCow,
                          canDelete: controller.canDeleteCow,
                          canTransferShed: controller.canTransferShed,
                          canViewShedTransferHistory: controller.canViewShedTransferHistory,
                          canAddMating: controller.canAddMating,
                          onTransferShed: () => controller.openShedTransferDialog(context, cow: cow),
                          onViewHistory: () => controller.openShedTransferHistoryDialog(context, cow: cow),
                          onAddPregnancy: () => controller.openDirectPregnancyDialog(context, cow: cow),
                          onRecordDelivery: () => controller.openDirectCalvingDialog(context, cow: cow),
                          onToggleStatus: () => controller.confirmToggleCowStatus(context, cow),
                          onMarkDied: () => controller.showMarkDiedDialog(context, cow),
                          onDelete: () => controller.confirmDeleteCow(context, cow),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
          if (isMobile)
            MobileListBottomLoader(
              hasMore: controller.hasMoreMobile,
              totalCount: controller.filteredCows.length,
            )
          else ...[
            const SizedBox(height: 8),
            CustomPagination(
              totalItems: controller.filteredCows.length,
              currentPage: controller.currentPage.value,
              rowsPerPage: controller.rowsPerPage.value,
              onPageChanged: (page) => controller.currentPage.value = page,
              onRowsPerPageChanged: (rows) {
                controller.rowsPerPage.value = rows;
                controller.currentPage.value = 1;
              },
            ),
          ],
        ],
      );
    });
  }
}

// ---------------------------------------------------------------------------
// COW STATUS BADGE (HIERARCHY: DELETED -> DIED -> INACTIVE -> ACTIVE)
// ---------------------------------------------------------------------------
Widget _buildCowStatusBadge({
  required BuildContext context,
  required CowModel cow,
  required bool isDark,
  required bool isUpdatingStatus,
  required bool isUpdatingDied,
  required VoidCallback onToggleStatus,
  required VoidCallback onMarkDied,
  bool canEdit = true,
  bool isMobile = false,
}) {
  // Hierarchy check:
  // 1. Delete -> "Deleted"
  // 2. Died -> "Died"
  // 3. InActive -> "InActive"
  // 4. Active -> "Active"

  // 1. First check: Is cattle deleted?
  if (cow.isDeleted || cow.isDelete) {
    return Tooltip(
      message: 'Deleted Cattle Record',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 7 : 8,
          vertical: isMobile ? 2.5 : 3.5,
        ),
        decoration: BoxDecoration(
          color: isDark ? Colors.red.withValues(alpha: 0.15) : AppColors.errorBg,
          borderRadius: BorderRadius.circular(isMobile ? 10 : 16),
          border: Border.all(
            color: AppColors.error.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              PhosphorIconsRegular.trash,
              size: isMobile ? 11 : 12,
              color: AppColors.error,
            ),
            SizedBox(width: isMobile ? 3 : 5),
            Text(
              'Deleted',
              style: TextStyle(
                fontSize: isMobile ? 10.5 : 11,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 2. Second check: If not deleted, is cattle died?
  if (cow.isDied || cow.isDead) {
    final dateStr = cow.sendDiedDate?.isNotEmpty == true ? ' on ${cow.sendDiedDate}' : '';
    return Tooltip(
      message: canEdit ? 'Died$dateStr (Click to edit)' : 'Died$dateStr',
      child: InkWell(
        borderRadius: BorderRadius.circular(isMobile ? 10 : 16),
        mouseCursor: canEdit ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onTap: (isUpdatingDied || !canEdit) ? null : onMarkDied,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 7 : 8,
            vertical: isMobile ? 2.5 : 3.5,
          ),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(isMobile ? 10 : 16),
            border: Border.all(
              color: Colors.red.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.heart_broken_rounded,
                size: isMobile ? 11 : 12,
                color: Colors.red.shade700,
              ),
              SizedBox(width: isMobile ? 3 : 5),
              Text(
                'Died',
                style: TextStyle(
                  fontSize: isMobile ? 10.5 : 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.red.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 3. Third check: If not died, is cattle active or inactive?
  final bool isActive = cow.isActive;
  return Tooltip(
    message: canEdit
        ? (isActive ? 'Active (Click to Deactivate)' : 'InActive (Click to Activate)')
        : (isActive ? 'Active' : 'InActive'),
    child: InkWell(
      borderRadius: BorderRadius.circular(isMobile ? 10 : 16),
      mouseCursor: canEdit ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onTap: (isUpdatingStatus || !canEdit) ? null : onToggleStatus,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 7 : 8,
          vertical: isMobile ? 2.5 : 3.5,
        ),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withValues(alpha: 0.12)
              : (isDark ? Colors.white10 : Colors.grey.shade200),
          borderRadius: BorderRadius.circular(isMobile ? 10 : 16),
          border: Border.all(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.35)
                : (isDark ? AppColors.borderDark : Colors.grey.shade400),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isUpdatingStatus)
              SizedBox(
                width: isMobile ? 9 : 10,
                height: isMobile ? 9 : 10,
                child: const CircularProgressIndicator(strokeWidth: 1.5),
              )
            else
              Container(
                width: isMobile ? 6 : 7,
                height: isMobile ? 6 : 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive ? AppColors.primary : Colors.grey.shade600,
                ),
              ),
            SizedBox(width: isMobile ? 4 : 5),
            Text(
              isActive ? 'Active' : 'InActive',
              style: TextStyle(
                fontSize: isMobile ? 10.5 : 11,
                fontWeight: FontWeight.w600,
                color: isActive
                    ? AppColors.primary
                    : (isDark ? AppColors.textSecondaryDark : Colors.grey.shade700),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// HOVERABLE TABLE ROW (DESKTOP - 24 Columns Cattle Registry Data Cells)
// ---------------------------------------------------------------------------
class _HoverableCowTableRow extends StatelessWidget {
  final int index;
  final CowModel cow;
  final bool isDark;
  final Set<CowTableColumn> visibleColumns;
  final CowController controller;
  final VoidCallback onView;

  const _HoverableCowTableRow({
    super.key,
    required this.index,
    required this.cow,
    required this.isDark,
    required this.visibleColumns,
    required this.controller,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    final visibleCols = CowTableColumn.values
        .where(visibleColumns.contains)
        .toList();
    final double rowWidth =
        50.0 + visibleCols.fold<double>(0.0, (sum, col) => sum + col.defaultWidth);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => controller.hoverManager.onRowHover(index),
      onExit: (_) => controller.hoverManager.onRowExit(index),
      child: GestureDetector(
        onTap: onView,
        child: ValueListenableBuilder<bool>(
          valueListenable: controller.hoverManager.notifierFor(index),
          builder: (context, isHovered, _) {
            return Container(
              height: 52,
              width: rowWidth,
              decoration: BoxDecoration(
                color: isHovered
                    ? (isDark
                        ? AppColors.surfaceDark.withValues(alpha: 0.85)
                        : AppColors.primary.withValues(alpha: 0.045))
                    : Colors.transparent,
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? AppColors.borderDark.withValues(alpha: 0.5)
                        : AppColors.borderLight,
                    width: 0.6,
                  ),
                ),
              ),
              child: Row(
                children: [
                  // 0. '#' Serial Number cell (standard across all modules)
                  SizedBox(
                    width: 50,
                    height: 52,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isHovered
                                ? (isDark ? AppColors.primaryLight : AppColors.primary)
                                : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ...visibleCols.map((col) => SizedBox(
                        width: col.defaultWidth,
                        height: 52,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _buildCellContent(col, context),
                          ),
                        ),
                      )),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCellContent(CowTableColumn col, BuildContext context) {
    switch (col) {
      case CowTableColumn.name:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                cow.columnName,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.open_in_new_rounded,
              size: 13,
              color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
            ),
          ],
        );
      case CowTableColumn.tag:
        return Text(
          cow.columnTag,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        );
      case CowTableColumn.type:
        return _buildTypeBadge(cow.columnType);
      case CowTableColumn.pregnant:
        return _buildPregnantBadge(cow.columnPregnant);
      case CowTableColumn.milking:
        return _buildMilkingBadge(cow.columnMilking);
      case CowTableColumn.status:
        return _buildStatusBadge();
      default:
        final val = col.getValue(cow);
        return Text(
          val,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        );
    }
  }

  Widget _buildTypeBadge(String typeText) {
    Color bg;
    Color fg;
    final lower = typeText.toLowerCase();
    if (lower.contains('milk') && lower.contains('preg')) {
      bg = isDark ? const Color(0xFF3B1E3B) : const Color(0xFFFCE7F3);
      fg = isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D);
    } else if (lower.contains('milk')) {
      bg = isDark ? const Color(0xFF0F3E2E) : const Color(0xFFDCFCE7);
      fg = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
    } else if (lower.contains('dry')) {
      bg = isDark ? const Color(0xFF3E2C0F) : const Color(0xFFFEF3C7);
      fg = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    } else if (lower.contains('preg')) {
      bg = isDark ? const Color(0xFF381B2B) : const Color(0xFFFFE4E6);
      fg = isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C);
    } else if (lower.contains('calf') || lower.contains('heifer')) {
      bg = isDark ? const Color(0xFF16324A) : const Color(0xFFE0F2FE);
      fg = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    } else {
      bg = isDark ? AppColors.surfaceDark : const Color(0xFFF3F4F6);
      fg = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(
        typeText.isEmpty ? '—' : typeText,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }

  Widget _buildPregnantBadge(String text) {
    final lower = text.trim().toLowerCase();
    final isPreg = lower == 'pregnant';
    if (isPreg) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF381B2B) : const Color(0xFFFFE4E6),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          'Pregnant',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text.isEmpty ? '—' : text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
        ),
      ),
    );
  }

  Widget _buildMilkingBadge(String text) {
    final lower = text.trim().toLowerCase();
    if (lower == 'milking') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F3E2E) : const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          'Milking',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
          ),
        ),
      );
    } else if (lower == 'non-milking' || lower == 'dry') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
          ),
        ),
      );
    }
    return Text(
      text.isEmpty ? '—' : text,
      style: TextStyle(
        fontSize: 12,
        color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
      ),
    );
  }

  Widget _buildStatusBadge() {
    Color bg;
    Color fg;
    String label;
    if (cow.isDeleted || cow.isDelete) {
      label = 'deleted';
      bg = isDark ? const Color(0xFF3E1A1A) : const Color(0xFFFEE2E2);
      fg = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    } else if (cow.isDied || cow.isDead) {
      label = 'died';
      bg = isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB);
      fg = isDark ? const Color(0xFFA3A3A3) : const Color(0xFF4B5563);
    } else if (!cow.isActive) {
      label = 'inactive';
      bg = isDark ? const Color(0xFF3E2C0F) : const Color(0xFFFEF3C7);
      fg = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    } else {
      label = 'active';
      bg = isDark ? const Color(0xFF0F3E2E) : const Color(0xFFDCFCE7);
      fg = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// STATIC PINNED ACTIONS CELL (Always visible on right edge without scrolling)
// ---------------------------------------------------------------------------
class _PinnedActionCell extends StatelessWidget {
  final int index;
  final CowModel cow;
  final bool isDark;
  final CowController controller;
  final bool canEdit;
  final bool canDelete;
  final bool canTransferShed;
  final bool canViewShedTransferHistory;
  final bool canAddMating;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onTransferShed;
  final VoidCallback onViewHistory;
  final VoidCallback? onAddPregnancy;
  final VoidCallback? onRecordDelivery;
  final VoidCallback onToggleStatus;
  final VoidCallback onMarkDied;
  final VoidCallback onDelete;

  const _PinnedActionCell({
    super.key,
    required this.index,
    required this.cow,
    required this.isDark,
    required this.controller,
    required this.canEdit,
    required this.canDelete,
    required this.canTransferShed,
    required this.canViewShedTransferHistory,
    this.canAddMating = false,
    required this.onView,
    required this.onEdit,
    required this.onTransferShed,
    required this.onViewHistory,
    this.onAddPregnancy,
    this.onRecordDelivery,
    required this.onToggleStatus,
    required this.onMarkDied,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => controller.hoverManager.onRowHover(index),
      onExit: (_) => controller.hoverManager.onRowExit(index),
      child: ValueListenableBuilder<bool>(
        valueListenable: controller.hoverManager.notifierFor(index),
        builder: (context, isHovered, _) {
          return Container(
            height: 52,
            width: 115,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: isHovered
                  ? (isDark
                      ? AppColors.surfaceDark.withValues(alpha: 0.85)
                      : AppColors.primary.withValues(alpha: 0.045))
                  : (isDark ? AppColors.cardDark : AppColors.cardLight),
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? AppColors.borderDark.withValues(alpha: 0.5)
                      : AppColors.borderLight,
                  width: 0.6,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. View Icon Button (Static & Always visible)
                _buildIconButton(
                  icon: PhosphorIconsRegular.eye,
                  tooltip: 'View Details',
                  onTap: onView,
                  color: isHovered
                      ? AppColors.primary
                      : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                ),
                if (cow.canEdit && canEdit) ...[
                  const SizedBox(width: 2),
                  // 2. Edit Icon Button (Static & Always visible)
                  _buildIconButton(
                    icon: PhosphorIconsRegular.pencilSimple,
                    tooltip: 'Edit Cattle',
                    onTap: onEdit,
                    color: isHovered
                        ? AppColors.secondary
                        : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                  ),
                ],
                const SizedBox(width: 2),
                // 3. More Menu (Popup)
                _buildMoreMenu(context),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 300),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        hoverColor: color.withValues(alpha: 0.12),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }

  Widget _buildMoreMenu(BuildContext context) {
    final hasTransfer = cow.canTransferShed && canTransferShed;
    final hasViewHistory = canViewShedTransferHistory;
    final canDirectRepro = canAddMating && cow.isFemale && cow.isActive && !cow.isDead && !cow.isDeleted;
    final canToggle = cow.canEdit && canEdit;
    final canDied = !cow.isDeleted && !cow.isDelete && cow.canEdit && canEdit;
    final canDel = !cow.isDeleted && !cow.isDelete && canDelete;

    if (!hasTransfer && !hasViewHistory && !canDirectRepro && !canToggle && !canDied && !canDel) {
      return const SizedBox(width: 28, height: 28);
    }

    return Tooltip(
      message: 'More options',
      waitDuration: const Duration(milliseconds: 300),
      child: Builder(
        builder: (btnContext) {
          return InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () {
              final box = btnContext.findRenderObject() as RenderBox?;
              final pos = box != null
                  ? box.localToGlobal(box.size.bottomRight(Offset.zero))
                  : Offset.zero;
              _showActionMenu(btnContext, pos);
            },
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              child: Icon(
                PhosphorIconsRegular.dotsThreeVertical,
                size: 16,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
          );
        },
      ),
    );
  }

  void _showActionMenu(BuildContext context, Offset position) {
    final RenderBox? overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;

    final hasTransfer = cow.canTransferShed && canTransferShed;
    final hasViewHistory = canViewShedTransferHistory;
    final canDirectRepro = canAddMating && cow.isFemale && cow.isActive && !cow.isDead && !cow.isDeleted;
    final canToggle = cow.canEdit && canEdit;
    final canDied = !cow.isDeleted && !cow.isDelete && cow.canEdit && canEdit;
    final canDel = !cow.isDeleted && !cow.isDelete && canDelete;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx - 160, position.dy, 160, 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      items: [
        if (hasTransfer)
          const PopupMenuItem(
            value: 'transfer',
            child: Row(
              children: [
                Icon(PhosphorIconsRegular.arrowsLeftRight, size: 16, color: AppColors.primary),
                SizedBox(width: 8),
                Text('Transfer Shed', style: TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
        if (hasViewHistory)
          const PopupMenuItem(
            value: 'history',
            child: Row(
              children: [
                Icon(PhosphorIconsRegular.clockCounterClockwise, size: 16),
                SizedBox(width: 8),
                Text('Transfer History', style: TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
        if (canDirectRepro) ...[
          const PopupMenuItem(
            value: 'add_pregnancy',
            child: Row(
              children: [
                Icon(PhosphorIconsRegular.heartStraight, size: 16, color: Color(0xFF10B981)),
                SizedBox(width: 8),
                Text('Add Pregnancy (Direct)', style: TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'record_delivery',
            child: Row(
              children: [
                Icon(PhosphorIconsRegular.sparkle, size: 16, color: Color(0xFF0D9488)),
                SizedBox(width: 8),
                Text('Record Delivery (Direct)', style: TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
        ],
        if (canToggle)
          PopupMenuItem(
            value: 'toggle_status',
            child: Row(
              children: [
                Icon(
                  cow.isActive ? PhosphorIconsRegular.pause : PhosphorIconsRegular.play,
                  size: 16,
                  color: cow.isActive ? Colors.amber.shade700 : AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(cow.isActive ? 'Deactivate' : 'Activate', style: const TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
        if (canDied)
          const PopupMenuItem(
            value: 'mark_died',
            child: Row(
              children: [
                Icon(PhosphorIconsRegular.skull, size: 16, color: Colors.blueGrey),
                SizedBox(width: 8),
                Text('Mark as Deceased', style: TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
        if (canDel)
          const PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(PhosphorIconsRegular.trash, size: 16, color: Colors.redAccent),
                SizedBox(width: 8),
                Text('Delete Cow', style: TextStyle(fontSize: 12.5, color: Colors.redAccent)),
              ],
            ),
          ),
      ],
    ).then((val) {
      if (val == null) return;
      switch (val) {
        case 'transfer':
          onTransferShed();
          break;
        case 'history':
          onViewHistory();
          break;
        case 'add_pregnancy':
          onAddPregnancy?.call();
          break;
        case 'record_delivery':
          onRecordDelivery?.call();
          break;
        case 'toggle_status':
          onToggleStatus();
          break;
        case 'mark_died':
          onMarkDied();
          break;
        case 'delete':
          onDelete();
          break;
      }
    });
  }
}

/// Interactive hoverable metric tile/// Interactive hoverable metric tile with smooth elevation lift, border glow,
/// and reactive theme adaptation.
class _HoverableMetricTile extends StatefulWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final bool isDark;
  final bool isValueTextSmall;
  final bool isCompact;
  final VoidCallback? onTap;

  const _HoverableMetricTile({
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.color,
    required this.isDark,
    this.isValueTextSmall = false,
    this.isCompact = false,
    this.onTap,
  });

  @override
  State<_HoverableMetricTile> createState() => _HoverableMetricTileState();
}

class _HoverableMetricTileState extends State<_HoverableMetricTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = widget.color;
    final isDark = widget.isDark;

    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
          padding: EdgeInsets.symmetric(
            horizontal: widget.isCompact ? 10 : 18,
            vertical: widget.isCompact ? 10 : 16,
          ),
          decoration: BoxDecoration(
            color: isDark
                ? (_isHovered ? AppColors.surfaceDark : AppColors.cardDark)
                : (_isHovered ? Colors.white : AppColors.cardLight),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _isHovered
                  ? effectiveColor.withValues(alpha: 0.60)
                  : (isDark ? AppColors.borderDark : AppColors.borderLight),
              width: 1.0,
            ),
            boxShadow: [
              if (_isHovered) ...[
                BoxShadow(
                  color: effectiveColor.withValues(alpha: 0.18),
                  blurRadius: 16,
                  spreadRadius: 1,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ] else ...[
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ],
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.all(widget.isCompact ? 8 : 12),
                decoration: BoxDecoration(
                  color: effectiveColor.withValues(alpha: _isHovered ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  widget.icon,
                  color: effectiveColor,
                  size: widget.isCompact ? 18 : 22,
                ),
              ),
              SizedBox(width: widget.isCompact ? 8 : 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.isCompact ? 11 : 12,
                        color: AppColors.textSecondaryLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.isCompact
                            ? 15
                            : (widget.isValueTextSmall ? 15 : 20),
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dropdown menu for secondary actions in header (Download Template, Transfer History).
/// Automatically opens on hover, and allows clicking.
class _HeaderMoreMenu extends StatefulWidget {
  final CowController controller;
  final bool isDark;

  const _HeaderMoreMenu({
    required this.controller,
    required this.isDark,
  });

  @override
  State<_HeaderMoreMenu> createState() => _HeaderMoreMenuState();
}

class _HeaderMoreMenuState extends State<_HeaderMoreMenu> {
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _overlayController = OverlayPortalController();
  Timer? _hideTimer;
  bool _isHovered = false;

  @override
  void dispose() {
    _hideTimer?.cancel();
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
    super.dispose();
  }

  void _showMenu() {
    _hideTimer?.cancel();
    if (!_overlayController.isShowing) {
      _overlayController.show();
    }
    if (!_isHovered) {
      setState(() => _isHovered = true);
    }
  }

  void _scheduleHideMenu() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        if (_overlayController.isShowing) {
          _overlayController.hide();
        }
        if (_isHovered) {
          setState(() => _isHovered = false);
        }
      }
    });
  }

  void _hideMenuImmediately() {
    _hideTimer?.cancel();
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
    if (_isHovered) {
      setState(() => _isHovered = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    return CompositedTransformTarget(
      link: _layerLink,
      child: OverlayPortal(
        controller: _overlayController,
        overlayChildBuilder: (context) {
          return Align(
            alignment: Alignment.topLeft,
            child: CompositedTransformFollower(
              link: _layerLink,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              offset: const Offset(0, 4),
              showWhenUnlinked: false,
              child: TapRegion(
                groupId: _layerLink,
                onTapOutside: (_) => _hideMenuImmediately(),
                child: MouseRegion(
                  onEnter: (_) => _showMenu(),
                  onExit: (_) => _scheduleHideMenu(),
                  child: Padding(
                    // Small top padding acts as a hover bridge from button to dropdown
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Material(
                      color: Colors.transparent,
                      elevation: 8,
                      shadowColor: Colors.black.withValues(alpha: isDark ? 0.4 : 0.15),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 250,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Obx(() {
                              final isDownloading = widget.controller.isDownloadingTemplate.value;
                              final pct = (widget.controller.downloadProgress.value * 100).toInt();
                              return _HoverMenuItem(
                                isDark: isDark,
                                icon: PhosphorIconsRegular.fileArrowDown,
                                iconColor: AppColors.primary,
                                title: isDownloading
                                    ? 'Downloading ($pct%)'
                                    : 'Download Template',
                                subtitle: 'Sample Excel (.xlsx) file',
                                isLoading: isDownloading,
                                onTap: () {
                                  _hideMenuImmediately();
                                  if (!isDownloading) {
                                    widget.controller.downloadTemplate();
                                  }
                                },
                              );
                            }),
                            if (widget.controller.canViewShedTransferHistory) ...[
                              Divider(
                                height: 8,
                                thickness: 0.8,
                                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                              ),
                              _HoverMenuItem(
                                isDark: isDark,
                                icon: PhosphorIconsRegular.clockCounterClockwise,
                                iconColor: AppColors.secondary,
                                title: 'Transfer History',
                                subtitle: 'Past shed movements log',
                                onTap: () {
                                  _hideMenuImmediately();
                                  widget.controller.openShedTransferHistoryDialog(context);
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        child: TapRegion(
          groupId: _layerLink,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => _showMenu(),
            onExit: (_) => _scheduleHideMenu(),
            child: GestureDetector(
              onTap: () {
                if (_overlayController.isShowing) {
                  _hideMenuImmediately();
                } else {
                  _showMenu();
                }
              },
              child: AnimatedContainer(
                duration: AppConstants.animationFast,
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: _isHovered
                      ? AppColors.primary.withValues(alpha: 0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppConstants.defaultBorderRadius),
                  border: Border.all(
                    color: _isHovered
                        ? AppColors.primary
                        : (isDark ? AppColors.borderDark : AppColors.borderLight),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Obx(() {
                      final isDownloading = widget.controller.isDownloadingTemplate.value;
                      if (isDownloading) {
                        return const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomInlineLoader(size: 14, strokeWidth: 2),
                            SizedBox(width: 6),
                          ],
                        );
                      }
                      return Icon(
                        PhosphorIconsRegular.dotsThreeVertical,
                        size: 16,
                        color: _isHovered
                            ? AppColors.primary
                            : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                      );
                    }),
                    const SizedBox(width: 6),
                    Text(
                      'More',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _isHovered
                            ? AppColors.primary
                            : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _isHovered ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: _isHovered
                            ? AppColors.primary
                            : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Item inside the hover dropdown menu.
class _HoverMenuItem extends StatefulWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isLoading;
  final VoidCallback onTap;

  const _HoverMenuItem({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  State<_HoverMenuItem> createState() => _HoverMenuItemState();
}

class _HoverMenuItemState extends State<_HoverMenuItem> {
  bool _itemHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _itemHovered = true),
      onExit: (_) => setState(() => _itemHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _itemHovered
                ? (isDark
                    ? AppColors.primary.withValues(alpha: 0.18)
                    : AppColors.primary.withValues(alpha: 0.08))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: widget.iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: widget.isLoading
                      ? const CustomInlineLoader(size: 16, strokeWidth: 2)
                      : Icon(widget.icon, size: 16, color: widget.iconColor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _itemHovered
                            ? AppColors.primary
                            : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Action menu for cattle table rows and cards that opens on hover (and tap).
class _CowActionHoverMenu extends StatefulWidget {
  final CowModel cow;
  final bool isDark;
  final bool isRowHovered;
  final VoidCallback onTransferShed;
  final VoidCallback onViewHistory;
  final VoidCallback onToggleStatus;
  final VoidCallback onMarkDied;
  final VoidCallback onDelete;
  final bool canEdit;
  final bool canDelete;
  final bool canTransferShed;
  final bool canViewShedTransferHistory;
  final bool canAddMating;
  final VoidCallback? onAddPregnancy;
  final VoidCallback? onRecordDelivery;

  const _CowActionHoverMenu({
    required this.cow,
    required this.isDark,
    this.isRowHovered = false,
    required this.onTransferShed,
    required this.onViewHistory,
    required this.onToggleStatus,
    required this.onMarkDied,
    required this.onDelete,
    this.canEdit = true,
    this.canDelete = true,
    this.canTransferShed = true,
    this.canViewShedTransferHistory = true,
    this.canAddMating = false,
    this.onAddPregnancy,
    this.onRecordDelivery,
  });

  @override
  State<_CowActionHoverMenu> createState() => _CowActionHoverMenuState();
}

class _CowActionHoverMenuState extends State<_CowActionHoverMenu> {
  static _CowActionHoverMenuState? _currentOpenMenu;

  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _overlayController = OverlayPortalController();
  Timer? _hideTimer;
  bool _isButtonHovered = false;
  bool _openUpwards = false;

  @override
  void dispose() {
    _hideTimer?.cancel();
    if (_currentOpenMenu == this) {
      _currentOpenMenu = null;
    }
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
    super.dispose();
  }

  void _calculatePosition() {
    if (!mounted) return;
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.hasSize) {
      final position = renderBox.localToGlobal(Offset.zero);
      final screenHeight = MediaQuery.of(context).size.height;
      final spaceBelow = screenHeight - (position.dy + renderBox.size.height);
      final shouldOpenUp = spaceBelow < 220 && position.dy > spaceBelow;
      if (_openUpwards != shouldOpenUp) {
        setState(() {
          _openUpwards = shouldOpenUp;
        });
      }
    }
  }

  void _showMenu() {
    _hideTimer?.cancel();
    if (_currentOpenMenu != null && _currentOpenMenu != this && _currentOpenMenu!.mounted) {
      _currentOpenMenu!._hideMenuImmediately();
    }
    _currentOpenMenu = this;

    _calculatePosition();

    if (!_overlayController.isShowing) {
      _overlayController.show();
    }
    if (!_isButtonHovered) {
      setState(() => _isButtonHovered = true);
    }
  }

  void _scheduleHideMenu() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        if (_overlayController.isShowing) {
          _overlayController.hide();
        }
        if (_isButtonHovered) {
          setState(() => _isButtonHovered = false);
        }
        if (_currentOpenMenu == this) {
          _currentOpenMenu = null;
        }
      }
    });
  }

  void _hideMenuImmediately() {
    _hideTimer?.cancel();
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
    if (_isButtonHovered) {
      setState(() => _isButtonHovered = false);
    }
    if (_currentOpenMenu == this) {
      _currentOpenMenu = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cow = widget.cow;
    final isDark = widget.isDark;
    final hasTransfer = cow.canTransferShed && widget.canTransferShed;
    final hasViewHistory = widget.canViewShedTransferHistory;
    final canDirectRepro = widget.canAddMating && cow.isFemale && cow.isActive && !cow.isDead && !cow.isDeleted;
    final canToggleStatus = cow.canEdit && widget.canEdit;
    final canMarkDied = !cow.isDeleted && !cow.isDelete && cow.canEdit && widget.canEdit;
    final canDelete = !cow.isDeleted && !cow.isDelete && widget.canDelete;

    if (!hasTransfer && !hasViewHistory && !canDirectRepro && !canToggleStatus && !canMarkDied && !canDelete) {
      return const SizedBox.shrink();
    }

    final isShowing = _overlayController.isShowing;
    final isActiveHover = _isButtonHovered || isShowing;
    final openUp = _openUpwards;

    return CompositedTransformTarget(
      link: _layerLink,
      child: OverlayPortal(
        controller: _overlayController,
        overlayChildBuilder: (context) {
          return Align(
            alignment: Alignment.topLeft,
            child: CompositedTransformFollower(
              link: _layerLink,
              targetAnchor: openUp ? Alignment.topRight : Alignment.bottomRight,
              followerAnchor: openUp ? Alignment.bottomRight : Alignment.topRight,
              offset: Offset(0, openUp ? -2 : 2),
              showWhenUnlinked: false,
              child: TapRegion(
                groupId: _layerLink,
                onTapOutside: (_) => _hideMenuImmediately(),
                child: MouseRegion(
                  onEnter: (_) => _showMenu(),
                  onExit: (_) => _scheduleHideMenu(),
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: openUp ? 0 : 3.0,
                      bottom: openUp ? 3.0 : 0,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      elevation: 8,
                      shadowColor: Colors.black.withValues(alpha: isDark ? 0.40 : 0.15),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 195,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (hasTransfer)
                              _CowRowHoverMenuItem(
                                isDark: isDark,
                                icon: PhosphorIconsRegular.arrowsLeftRight,
                                iconColor: AppColors.primary,
                                title: 'Transfer Shed',
                                onTap: () {
                                  _hideMenuImmediately();
                                  widget.onTransferShed();
                                },
                              ),
                            if (hasViewHistory)
                              _CowRowHoverMenuItem(
                                isDark: isDark,
                                icon: PhosphorIconsRegular.clockCounterClockwise,
                                iconColor: AppColors.secondary,
                                title: 'Shed History',
                                onTap: () {
                                  _hideMenuImmediately();
                                  widget.onViewHistory();
                                },
                              ),
                            if (canDirectRepro) ...[
                              _CowRowHoverMenuItem(
                                isDark: isDark,
                                icon: PhosphorIconsRegular.heartStraight,
                                iconColor: const Color(0xFF10B981),
                                title: 'Add Pregnancy (Direct)',
                                onTap: () {
                                  _hideMenuImmediately();
                                  widget.onAddPregnancy?.call();
                                },
                              ),
                              _CowRowHoverMenuItem(
                                isDark: isDark,
                                icon: PhosphorIconsRegular.sparkle,
                                iconColor: const Color(0xFF0D9488),
                                title: 'Record Delivery (Direct)',
                                onTap: () {
                                  _hideMenuImmediately();
                                  widget.onRecordDelivery?.call();
                                },
                              ),
                            ],
                            if (canToggleStatus)
                              _CowRowHoverMenuItem(
                                isDark: isDark,
                                icon: cow.isActive
                                    ? Icons.power_settings_new_rounded
                                    : Icons.check_circle_outline_rounded,
                                iconColor: cow.isActive ? Colors.orange : AppColors.primary,
                                title: cow.isActive ? 'Set InActive' : 'Set Active',
                                onTap: () {
                                  _hideMenuImmediately();
                                  widget.onToggleStatus();
                                },
                              ),
                            if (canMarkDied) ...[
                              if (hasTransfer || hasViewHistory || canToggleStatus)
                                Divider(
                                  height: 6,
                                  thickness: 0.8,
                                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                                ),
                              _CowRowHoverMenuItem(
                                isDark: isDark,
                                icon: Icons.heart_broken_rounded,
                                iconColor: Colors.red.shade700,
                                textColor: Colors.red.shade700,
                                title: (cow.isDead || cow.isDied)
                                    ? 'Update Death Date'
                                    : 'Mark as Died',
                                onTap: () {
                                  _hideMenuImmediately();
                                  widget.onMarkDied();
                                },
                              ),
                            ],
                            if (canDelete) ...[
                              if (hasTransfer || hasViewHistory || canToggleStatus || canMarkDied)
                                Divider(
                                  height: 6,
                                  thickness: 0.8,
                                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                                ),
                              _CowRowHoverMenuItem(
                                isDark: isDark,
                                icon: PhosphorIconsRegular.trash,
                                iconColor: AppColors.error,
                                textColor: AppColors.error,
                                isDestructive: true,
                                title: 'Delete Record',
                                onTap: () {
                                  _hideMenuImmediately();
                                  widget.onDelete();
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        child: TapRegion(
          groupId: _layerLink,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => _showMenu(),
            onExit: (_) => _scheduleHideMenu(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (_overlayController.isShowing) {
                  _hideMenuImmediately();
                } else {
                  _showMenu();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isActiveHover
                      ? (isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : AppColors.primary.withValues(alpha: 0.10))
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isActiveHover
                        ? (isDark ? AppColors.borderDark : AppColors.borderLight)
                        : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Icon(
                    PhosphorIconsRegular.dotsThreeVertical,
                    size: 18,
                    color: isActiveHover
                        ? (isDark ? Colors.white : AppColors.primary)
                        : (widget.isRowHovered
                            ? (isDark ? Colors.white : Colors.black87)
                            : (isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Item inside the cow row action hover dropdown menu.
class _CowRowHoverMenuItem extends StatefulWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String title;
  final Color? textColor;
  final bool isDestructive;
  final VoidCallback onTap;

  const _CowRowHoverMenuItem({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.title,
    this.textColor,
    this.isDestructive = false,
    required this.onTap,
  });

  @override
  State<_CowRowHoverMenuItem> createState() => _CowRowHoverMenuItemState();
}

class _CowRowHoverMenuItemState extends State<_CowRowHoverMenuItem> {
  bool _isItemHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final defaultTextColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final itemTextColor = widget.textColor ?? defaultTextColor;

    final hoverBg = widget.isDestructive
        ? AppColors.error.withValues(alpha: isDark ? 0.22 : 0.08)
        : (isDark
            ? AppColors.primary.withValues(alpha: 0.18)
            : AppColors.primary.withValues(alpha: 0.08));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isItemHovered = true),
      onExit: (_) => setState(() => _isItemHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 130),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: _isItemHovered ? hoverBg : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 16,
                color: _isItemHovered && !widget.isDestructive && widget.textColor == null
                    ? AppColors.primary
                    : widget.iconColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: _isItemHovered ? FontWeight.w600 : FontWeight.w500,
                    color: _isItemHovered && !widget.isDestructive && widget.textColor == null
                        ? AppColors.primary
                        : itemTextColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------
// HOVERABLE CARD (MOBILE / TABLET)
// -------------------------------------------------------------
class _HoverableListCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  const _HoverableListCard({required this.child, this.margin});

  @override
  State<_HoverableListCard> createState() => _HoverableListCardState();
}

class _HoverableListCardState extends State<_HoverableListCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeInOut,
        margin: widget.margin,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isHovered
                ? (isDark ? AppColors.primaryLight : AppColors.primary.withValues(alpha: 0.45))
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: _isHovered ? 1.2 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _isHovered ? 0.08 : 0.03),
              blurRadius: _isHovered ? 8 : 3,
              offset: Offset(0, _isHovered ? 3 : 1),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}
