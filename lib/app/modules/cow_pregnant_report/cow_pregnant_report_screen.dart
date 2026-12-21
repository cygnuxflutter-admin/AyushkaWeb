import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/utils/responsive_layout.dart';
import '../../core/values/app_colors.dart';
import '../../core/values/app_constants.dart';
import '../../core/widgets/custom_loader.dart';
import '../../core/widgets/global_gaushala_selector.dart';
import '../../core/widgets/header_user_profile_badge.dart';
import '../../data/models/cow_pregnant_report_model.dart';
import '../../data/models/shed_model.dart';
import '../dashboard/widgets/mobile_drawer.dart';
import '../dashboard/widgets/web_sidebar.dart';
import '../notification/widgets/notification_bell_widget.dart';
import 'cow_pregnant_report_controller.dart';

class CowPregnantReportScreen extends GetView<CowPregnantReportController> {
  const CowPregnantReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobileBuilder: (context) => _buildMobileScaffold(context),
      tabletBuilder: (context) => _buildTabletScaffold(context),
      desktopBuilder: (context) => _buildDesktopScaffold(context),
    );
  }

  // ===========================================================================
  // DESKTOP / TABLET / MOBILE SCAFFOLDS
  // ===========================================================================
  Widget _buildDesktopScaffold(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          Obx(
            () => WebSidebar(
              isCollapsed: controller.isSidebarCollapsed.value,
              onToggle: controller.toggleSidebar,
              currentUser: controller.currentUser,
              onLogout: controller.logout,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _buildDesktopHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppConstants.maxContentWidth,
                        ),
                        child: _buildMainContent(context),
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

  Widget _buildTabletScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pregnant / Cattle Type Report'),
        actions: [
          const NotificationBellWidget(),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: controller.fetchReport,
          ),
        ],
      ),
      drawer: MobileDrawer(
        currentUser: controller.currentUser,
        onLogout: controller.logout,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: _buildMainContent(context),
      ),
    );
  }

  Widget _buildMobileScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cattle Type & Pregnant'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: controller.fetchReport,
          ),
        ],
      ),
      drawer: MobileDrawer(
        currentUser: controller.currentUser,
        onLogout: controller.logout,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: _buildMainContent(context),
      ),
    );
  }

  Widget _buildDesktopHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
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
                    PhosphorIconsRegular.clipboardText,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pregnant / Cattle Type Report',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Shed-wise Pregnant & Cattle Type Register',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: isDark
                              ? AppColors.textMutedDark
                              : AppColors.textMutedLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlobalGaushalaSelector(),
              const SizedBox(width: 10),
              const NotificationBellWidget(),
              const SizedBox(width: 12),
              HeaderUserProfileBadge(user: controller.currentUser),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MAIN REPORT CONTENT
  // ===========================================================================
  Widget _buildMainContent(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummaryBanner(isDark),
        const SizedBox(height: 16),
        _buildFiltersCard(context, isDark),
        const SizedBox(height: 18),
        Obx(() {
          if (controller.isLoading.value) {
            return _buildLoadingState(isDark);
          }
          if (controller.errorMessage.value.isNotEmpty) {
            return _buildErrorState(isDark);
          }
          final data = controller.reportData.value;
          if (data == null || (data.sheds.isEmpty && data.rows.isEmpty)) {
            return _buildEmptyState(isDark);
          }

          if (controller.viewMode.value == 'combined') {
            return _buildCombinedRegisterView(context, data, isDark);
          }
          return _buildShedWiseView(data, isDark);
        }),
      ],
    );
  }

  Widget _buildSummaryBanner(bool isDark) {
    return Obx(() {
      final data = controller.reportData.value;
      final displayDate = (data != null && data.displayDate.isNotEmpty)
          ? data.displayDate
          : controller.selectedDateDisplay;
      final totalCows = data?.totalCows ?? 0;
      final shedCount = data?.sheds.length ?? 0;

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Wrap(
          spacing: 16,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  PhosphorIconsRegular.cow,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                const Text(
                  'Pregnant / Cattle Type Report',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _buildInfoBadge(
                  icon: PhosphorIconsRegular.calendarBlank,
                  label: 'Date: $displayDate',
                  isDark: isDark,
                ),
                _buildInfoBadge(
                  icon: PhosphorIconsRegular.barn,
                  label: '$shedCount Sheds',
                  isDark: isDark,
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        PhosphorIconsRegular.usersThree,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Total: $totalCows Cows',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildInfoBadge({
    required IconData icon,
    required String label,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // FILTERS CARD
  // ===========================================================================
  Widget _buildFiltersCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Row 1: Milking Status & Pregnant Status Filter Chips
          Obx(() {
            final String activeMilking = controller.selectedIsMilking.value;
            final String activePregnant = controller.selectedIsPregnant.value;

            return Wrap(
              spacing: 16,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Milking Status:',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.textMutedDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                    _buildFilterChip(
                      label: 'All',
                      isSelected: activeMilking == 'all',
                      onTap: () => controller.setIsMilking('all'),
                      isDark: isDark,
                    ),
                    _buildFilterChip(
                      label: 'Milking',
                      isSelected: activeMilking == 'true',
                      onTap: () => controller.setIsMilking('true'),
                      isDark: isDark,
                    ),
                    _buildFilterChip(
                      label: 'Non-Milking',
                      isSelected: activeMilking == 'false',
                      onTap: () => controller.setIsMilking('false'),
                      isDark: isDark,
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Pregnant Status:',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.textMutedDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                    _buildFilterChip(
                      label: 'All',
                      isSelected: activePregnant == 'all',
                      onTap: () => controller.setIsPregnant('all'),
                      isDark: isDark,
                    ),
                    _buildFilterChip(
                      label: 'Pregnant',
                      isSelected: activePregnant == 'true',
                      onTap: () => controller.setIsPregnant('true'),
                      isDark: isDark,
                    ),
                    _buildFilterChip(
                      label: 'Non-Pregnant',
                      isSelected: activePregnant == 'false',
                      onTap: () => controller.setIsPregnant('false'),
                      isDark: isDark,
                    ),
                  ],
                ),
              ],
            );
          }),

          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: AppColors.dividerLight),
          const SizedBox(height: 14),

          // Row 2: Shed Filter, Reference Date Picker, View Mode, Refresh, Export Excel
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildShedDropdown(isDark),
                  _buildDatePickerButton(context, isDark),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildViewModeToggle(isDark),
                  OutlinedButton.icon(
                    onPressed: controller.fetchReport,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: const Text(
                      'Refresh',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Obx(() {
                    final exporting = controller.isExporting.value;
                    return ElevatedButton.icon(
                      onPressed: exporting ? null : controller.exportPdf,
                      icon: exporting
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(PhosphorIconsRegular.filePdf, size: 17),
                      label: Text(
                        exporting ? 'Exporting...' : 'Download PDF',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E6930),
                        foregroundColor: Colors.white,
                        elevation: 1,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : (isDark ? AppColors.cardDark : AppColors.backgroundLight),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected
                ? Colors.white
                : (isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textPrimaryLight),
          ),
        ),
      ),
    );
  }

  Widget _buildShedDropdown(bool isDark) {
    return Obx(() {
      final List<ShedModel> sheds = controller.availableSheds;
      final String? selected = controller.selectedShedNumber.value;
      final bool isFiltered = selected != null && selected.isNotEmpty;

      final Map<String, String> shedLabels = <String, String>{};
      for (final shed in sheds) {
        final value = shed.shedNumber.trim().isNotEmpty
            ? shed.shedNumber.trim()
            : shed.display;
        if (value.isEmpty || shedLabels.containsKey(value)) continue;
        final name = shed.shedName.trim();
        final label = (name.isNotEmpty &&
                name.toUpperCase() != value.toUpperCase())
            ? 'Shed $value - $name'
            : 'Shed $value';
        shedLabels[value] = label;
      }

      final activeValue =
          (selected != null && shedLabels.containsKey(selected))
              ? selected
              : null;

      return Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isFiltered
              ? AppColors.primary.withValues(alpha: 0.08)
              : (isDark ? AppColors.cardDark : AppColors.backgroundLight),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isFiltered
                ? AppColors.primary.withValues(alpha: 0.5)
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              PhosphorIconsRegular.barn,
              size: 16,
              color: isFiltered
                  ? AppColors.primary
                  : (isDark
                      ? AppColors.textMutedDark
                      : AppColors.textSecondaryLight),
            ),
            const SizedBox(width: 8),
            DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: activeValue,
                isDense: true,
                menuMaxHeight: 280,
                dropdownColor: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(10),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: isFiltered ? FontWeight.w600 : FontWeight.w500,
                  color: isFiltered
                      ? AppColors.primary
                      : (isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All Sheds'),
                  ),
                  ...shedLabels.entries.map(
                    (entry) => DropdownMenuItem<String?>(
                      value: entry.key,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          entry.value,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                ],
                onChanged: controller.setShedNumber,
              ),
            ),
            if (isFiltered) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: () => controller.setShedNumber(null),
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                    Icons.close_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildDatePickerButton(BuildContext context, bool isDark) {
    return Obx(() {
      return InkWell(
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: controller.selectedDate.value,
            firstDate: DateTime(2020),
            lastDate: DateTime.now().add(const Duration(days: 365)),
          );
          if (picked != null) {
            controller.setDate(picked);
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                PhosphorIconsRegular.calendarBlank,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                controller.selectedDateDisplay,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_drop_down_rounded,
                size: 18,
                color: isDark
                    ? AppColors.textMutedDark
                    : AppColors.textSecondaryLight,
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildViewModeToggle(bool isDark) {
    return Obx(() {
      final isCombined = controller.viewMode.value == 'combined';
      return Container(
        height: 38,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModePill(
              label: 'Shed-wise',
              icon: PhosphorIconsRegular.barn,
              isSelected: !isCombined,
              onTap: () => controller.setViewMode('shed_wise'),
              isDark: isDark,
            ),
            _buildModePill(
              label: 'Combined',
              icon: PhosphorIconsRegular.columns,
              isSelected: isCombined,
              onTap: () => controller.setViewMode('combined'),
              isDark: isDark,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildModePill({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? Colors.white
                  : (isDark
                      ? AppColors.textMutedDark
                      : AppColors.textSecondaryLight),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark
                        ? AppColors.textMutedDark
                        : AppColors.textSecondaryLight),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // REPORT VIEWS (SHED-WISE & COMBINED 2-COLUMN REGISTER)
  // ===========================================================================
  Widget _buildShedWiseView(CowPregnantReportModel data, bool isDark) {
    final groups = data.sheds;
    if (groups.isEmpty) {
      return _buildSingleRegisterCard(
        title: 'All Cattle',
        totalCows: data.rows.length,
        rows: data.rows,
        isDark: isDark,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < groups.length; i++) ...[
          _buildSingleRegisterCard(
            title: groups[i].displayTitle,
            totalCows: groups[i].totalCows,
            rows: groups[i].rows,
            isDark: isDark,
          ),
          if (i < groups.length - 1) const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildSingleRegisterCard({
    required String title,
    required int totalCows,
    required List<CowPregnantReportRow> rows,
    required bool isDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.cardDark
                  : AppColors.primary.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(13),
                topRight: Radius.circular(13),
              ),
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.barn,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$totalCows Cows',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No cattle found in this shed for the selected filters.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: isDark
                        ? AppColors.textMutedDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  isDark ? const Color(0xFF1E2B1E) : const Color(0xFFF6F9F5),
                ),
                columnSpacing: 28,
                columns: const [
                  DataColumn(label: Text('SL. No.')),
                  DataColumn(label: Text("Cattle I'D")),
                  DataColumn(label: Text('PREG. Time')),
                  DataColumn(label: Text('Type')),
                  DataColumn(label: Text('PREG. Date')),
                ],
                rows: List<DataRow>.generate(rows.length, (idx) {
                  final row = rows[idx];
                  final sl = row.slNo > 0 ? row.slNo : (idx + 1);
                  return DataRow(
                    cells: [
                      DataCell(Text('$sl')),
                      DataCell(
                        Text(
                          row.displayCattleId,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(Text(row.displayPregTime)),
                      DataCell(Text(row.displayTypeName)),
                      DataCell(Text(row.displayPregDate)),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCombinedRegisterView(
    BuildContext context,
    CowPregnantReportModel data,
    bool isDark,
  ) {
    final rows = data.rows;
    if (rows.isEmpty) {
      return _buildEmptyState(isDark);
    }

    final isWide = !ResponsiveLayout.isMobile(context);
    if (!isWide || rows.length <= 1) {
      return _buildSingleRegisterCard(
        title: 'Combined Cattle Register',
        totalCows: rows.length,
        rows: rows,
        isDark: isDark,
      );
    }

    final mid = (rows.length / 2).ceil();
    final leftRows = rows.sublist(0, mid);
    final rightRows = rows.sublist(mid);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildSingleRegisterCard(
            title: 'Register (1 – $mid)',
            totalCows: leftRows.length,
            rows: leftRows,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildSingleRegisterCard(
            title: 'Register (${mid + 1} – ${rows.length})',
            totalCows: rightRows.length,
            rows: rightRows,
            isDark: isDark,
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // STATES (LOADING / EMPTY / ERROR)
  // ===========================================================================
  Widget _buildLoadingState(bool isDark) {
    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      alignment: Alignment.center,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomInlineLoader(size: 30, strokeWidth: 3),
          SizedBox(height: 14),
          Text(
            'Loading Pregnant & Cattle Type Report...',
            style: TextStyle(fontFamily: 'Poppins', fontSize: 13.5),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            PhosphorIconsRegular.cow,
            size: 44,
            color: AppColors.primary,
          ),
          const SizedBox(height: 12),
          const Text(
            'No cattle found for selected type/shed',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: controller.clearFilters,
            child: const Text('Clear Filters'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(bool isDark) {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 42,
            color: AppColors.error,
          ),
          const SizedBox(height: 12),
          Text(
            controller.errorMessage.value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 13.5),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: controller.fetchReport,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
