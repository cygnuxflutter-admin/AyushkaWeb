import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/utils/responsive_layout.dart';
import '../../core/values/app_colors.dart';
import '../../core/values/app_constants.dart';
import '../../core/widgets/custom_loader.dart';
import '../../core/widgets/global_gaushala_selector.dart';
import '../../core/widgets/header_user_profile_badge.dart';
import '../../core/widgets/notification_bell_widget.dart';
import '../../data/models/cow_pregnant_report_model.dart';
import '../../data/models/cow_reproduction_report_models.dart';
import '../../data/models/shed_model.dart';
import '../dashboard/widgets/mobile_drawer.dart';
import '../dashboard/widgets/web_sidebar.dart';
import 'cow_reproduction_report_controller.dart';
import 'widgets/reproduction_cow_detail_dialog.dart';

class CowReproductionReportScreen
    extends GetView<CowReproductionReportController> {
  const CowReproductionReportScreen({super.key});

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
        title: const Text('Female Cow Reproduction Reports'),
        actions: [
          const NotificationBellWidget(),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: controller.fetchCurrentTabReport,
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
        title: const Text('Reproduction Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: controller.fetchCurrentTabReport,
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
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            PhosphorIconsRegular.heartbeat,
            color: AppColors.primary,
            size: 24,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Female Cow Reproduction Reports',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Pregnancy, Delivery & Abortion Analytics',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          const GlobalGaushalaSelector(),
          const SizedBox(width: 12),
          const NotificationBellWidget(),
          const SizedBox(width: 12),
          const HeaderUserProfileBadge(),
        ],
      ),
    );
  }

  // ===========================================================================
  // MAIN CONTENT
  // ===========================================================================
  Widget _buildMainContent(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTabBar(context, isDark),
        const SizedBox(height: 16),
        _buildFiltersBar(context, isDark),
        const SizedBox(height: 18),
        Obx(() {
          if (controller.isLoading.value) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 64),
              child: Center(child: CustomInlineLoader()),
            );
          }

          if (controller.errorMessage.value.isNotEmpty) {
            return _buildErrorState(
              context,
              controller.errorMessage.value,
              isDark,
            );
          }

          switch (controller.currentTabIndex.value) {
            case 0:
              return _buildReproductionTab(context, isDark);
            case 1:
              return _buildPregnancyTab(context, isDark);
            case 2:
              return _buildDeliveryTab(context, isDark);
            case 3:
              return _buildAbortionTab(context, isDark);
            default:
              return const SizedBox.shrink();
          }
        }),
      ],
    );
  }

  // ===========================================================================
  // TABS
  // ===========================================================================
  Widget _buildTabBar(BuildContext context, bool isDark) {
    final tabs = const [
      (0, 'All-in-One Summary', PhosphorIconsRegular.squaresFour),
      (1, 'Pregnancy Report', PhosphorIconsRegular.heartStraight),
      (2, 'Delivery Report', PhosphorIconsRegular.sparkle),
      (3, 'Abortion Report', PhosphorIconsRegular.prohibit),
    ];

    return Obx(() {
      final selected = controller.currentTabIndex.value;
      return Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: tabs.map((t) {
              final isSelected = selected == t.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InkWell(
                  onTap: () => controller.setTab(t.$1),
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          t.$3,
                          size: 17,
                          color: isSelected
                              ? Colors.white
                              : (isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          t.$2,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : (isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      );
    });
  }

  // ===========================================================================
  // FILTERS BAR
  // ===========================================================================
  Widget _buildFiltersBar(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Obx(() {
        final tab = controller.currentTabIndex.value;
        final showDateRange = tab == 2 || tab == 3;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Search by Tag ID / Name / Cow ID
            SizedBox(
              width: 220,
              child: TextField(
                onChanged: controller.setCowSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search Tag ID / Name...',
                  prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass, size: 18),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),

            // Shed Dropdown
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<String?>(
                initialValue: controller.selectedShedId.value,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Shed',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All Sheds'),
                  ),
                  ...controller.availableSheds.map((ShedModel s) {
                    final label = s.shedNumber.isNotEmpty
                        ? 'Shed ${s.shedNumber}${s.shedName.isNotEmpty ? ' - ${s.shedName}' : ''}'
                        : s.shedName;
                    return DropdownMenuItem<String?>(
                      value: s.id,
                      child: Text(label, overflow: TextOverflow.ellipsis),
                    );
                  }),
                ],
                onChanged: (val) {
                  final match = controller.availableSheds
                      .firstWhereOrNull((s) => s.id == val);
                  controller.setShed(match);
                },
              ),
            ),

            // Milking Status Dropdown
            SizedBox(
              width: 175,
              child: DropdownButtonFormField<String>(
                key: ValueKey('milking_${controller.selectedIsMilking.value}'),
                initialValue: controller.selectedIsMilking.value,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Milking Status',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: const [
                  DropdownMenuItem<String>(
                    value: 'all',
                    child: Text('All'),
                  ),
                  DropdownMenuItem<String>(
                    value: 'true',
                    child: Text('Milking'),
                  ),
                  DropdownMenuItem<String>(
                    value: 'false',
                    child: Text('Non-Milking'),
                  ),
                ],
                onChanged: controller.setIsMilking,
              ),
            ),

            // Pregnant Status Dropdown
            SizedBox(
              width: 185,
              child: DropdownButtonFormField<String>(
                key: ValueKey('pregnant_${controller.selectedIsPregnant.value}'),
                initialValue: controller.selectedIsPregnant.value,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Pregnant Status',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: const [
                  DropdownMenuItem<String>(
                    value: 'all',
                    child: Text('All'),
                  ),
                  DropdownMenuItem<String>(
                    value: 'true',
                    child: Text('Pregnant'),
                  ),
                  DropdownMenuItem<String>(
                    value: 'false',
                    child: Text('Non-Pregnant'),
                  ),
                ],
                onChanged: controller.setIsPregnant,
              ),
            ),

            // Reference Date Picker
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: controller.selectedDate.value,
                  firstDate: DateTime(2015),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  helpText: 'SELECT REFERENCE DATE',
                );
                if (picked != null) controller.setDate(picked);
              },
              icon: const Icon(PhosphorIconsRegular.calendar, size: 17),
              label: Text('Date: ${controller.selectedDateFormatted}'),
            ),

            // Date Range Picker (Delivery & Abortion tabs)
            if (showDateRange) ...[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  final range = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2015),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDateRange: controller.startDate.value != null &&
                            controller.endDate.value != null
                        ? DateTimeRange(
                            start: controller.startDate.value!,
                            end: controller.endDate.value!,
                          )
                        : null,
                  );
                  if (range != null) {
                    controller.setDateRange(range.start, range.end);
                  }
                },
                icon: const Icon(PhosphorIconsRegular.calendarBlank, size: 17),
                label: Text(
                  controller.startDateFormatted != null &&
                          controller.endDateFormatted != null
                      ? '${controller.startDateFormatted} → ${controller.endDateFormatted}'
                      : 'Date Range (Optional)',
                ),
              ),
              if (controller.startDate.value != null)
                IconButton(
                  tooltip: 'Clear Date Range',
                  onPressed: controller.clearDateRange,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
            ],

            // Group by Shed Toggle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Group by Shed',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 6),
                  Switch(
                    value: controller.groupByShed.value,
                    onChanged: controller.toggleGroupByShed,
                  ),
                ],
              ),
            ),

            // Excel Export on Pregnancy tab
            if (tab == 1)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF15803D),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: controller.isExporting.value
                    ? null
                    : controller.exportPregnantExcel,
                icon: controller.isExporting.value
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(PhosphorIconsRegular.fileXls, size: 18),
                label: const Text('Export Excel'),
              ),

            // Clear & Refresh
            TextButton.icon(
              onPressed: controller.clearAllFilters,
              icon: const Icon(PhosphorIconsRegular.arrowCounterClockwise, size: 16),
              label: const Text('Reset'),
            ),
          ],
        );
      }),
    );
  }

  // ===========================================================================
  // TAB 1: ALL-IN-ONE REPRODUCTION SUMMARY
  // ===========================================================================
  Widget _buildReproductionTab(BuildContext context, bool isDark) {
    final data = controller.reproductionReport.value;
    if (data == null) return _buildEmptyState(isDark);

    final filteredRows = data.rows
        .where((r) => controller.matchesSearch(
            r.tagId, r.calfName, r.cattleId, r.cowId))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildKpiGrid([
          _KpiSpec(
            'Total Female Cows',
            '${data.totalCows}',
            PhosphorIconsRegular.cow,
            AppColors.primary,
          ),
          _KpiSpec(
            'Currently Pregnant',
            '${data.summary.currentlyPregnant}',
            PhosphorIconsRegular.heartStraight,
            const Color(0xFF10B981),
          ),
          _KpiSpec(
            'Total Deliveries',
            '${data.summary.totalDeliveries}',
            PhosphorIconsRegular.sparkle,
            const Color(0xFF0D9488),
          ),
          _KpiSpec(
            'Total Abortions',
            '${data.summary.totalAbortions}',
            PhosphorIconsRegular.prohibit,
            const Color(0xFFEA580C),
          ),
        ], isDark),
        const SizedBox(height: 18),
        if (controller.groupByShed.value) ...[
          if (data.sheds.isEmpty)
            _buildEmptyState(isDark)
          else
            ...data.sheds.map((shedGroup) {
              final rows = shedGroup.rows
                  .where((r) => controller.matchesSearch(
                      r.tagId, r.calfName, r.cattleId, r.cowId))
                  .toList();
              if (rows.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildShedSectionCard(
                  title: shedGroup.displayTitle,
                  count: rows.length,
                  isDark: isDark,
                  child: _buildReproductionTable(context, rows, isDark),
                ),
              );
            }),
        ] else if (filteredRows.isEmpty)
          _buildEmptyState(isDark)
        else
          _buildTableContainer(
            isDark: isDark,
            child: _buildReproductionTable(context, filteredRows, isDark),
          ),
      ],
    );
  }

  Widget _buildReproductionTable(
    BuildContext context,
    List<ReproductionReportRow> rows,
    bool isDark,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false,
        headingRowHeight: 44,
        dataRowMinHeight: 52,
        dataRowMaxHeight: 68,
        columnSpacing: 20,
        columns: const [
          DataColumn(label: Text('SL No')),
          DataColumn(label: Text('Tag ID')),
          DataColumn(label: Text('Name')),
          DataColumn(label: Text('Type')),
          DataColumn(label: Text('Shed')),
          DataColumn(label: Text('Breeding Status')),
          DataColumn(label: Text('Pregnant?')),
          DataColumn(label: Text('Deliveries')),
          DataColumn(label: Text('Abortions')),
        ],
        rows: rows.asMap().entries.map((entry) {
          final idx = entry.key;
          final r = entry.value;
          final sl = r.slNo > 0 ? r.slNo : idx + 1;
          return DataRow(
            onSelectChanged: (_) =>
                ReproductionCowDetailDialog.show(context, r),
            cells: [
              DataCell(Text('$sl')),
              DataCell(
                Text(
                  _dash(r.tagId),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              DataCell(Text(_dash(r.calfName))),
              DataCell(Text(_dash(r.type?.typeName ?? ''))),
              DataCell(Text(_formatShed(r.shed))),
              DataCell(Text(_dash(r.breedingStatus))),
              DataCell(
                r.pregnancy.isPregnant
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Yes',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF10B981),
                              ),
                            ),
                          ),
                          if (r.pregnancy.pregTime.isNotEmpty ||
                              r.pregnancy.expectedCalvingDate.isNotEmpty)
                            Text(
                              '${r.pregnancy.pregTime}${r.pregnancy.expectedCalvingDate.isNotEmpty ? ' • Exp: ${r.pregnancy.expectedCalvingDate}' : ''}',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                        ],
                      )
                    : const Text('No'),
              ),
              DataCell(
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r.delivery.totalDeliveries}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (r.delivery.lastDeliveryDate.isNotEmpty)
                      Text(
                        'Last: ${r.delivery.lastDeliveryDate}',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                  ],
                ),
              ),
              DataCell(
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r.abortion.totalAbortions}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: r.abortion.totalAbortions > 0
                            ? const Color(0xFFEA580C)
                            : null,
                      ),
                    ),
                    if (r.abortion.lastAbortionDate.isNotEmpty)
                      Text(
                        'Last: ${r.abortion.lastAbortionDate}',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ===========================================================================
  // TAB 2: PREGNANCY REPORT (Existing /api/v1/cows/pregnant-report)
  // ===========================================================================
  Widget _buildPregnancyTab(BuildContext context, bool isDark) {
    final data = controller.pregnantReport.value;
    if (data == null) return _buildEmptyState(isDark);

    final filteredRows = data.rows
        .where((r) => controller.matchesSearch(
            r.tagId, r.calfName, r.cattleId, r.cowId))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildKpiGrid([
          _KpiSpec(
            'Total Pregnant Cows',
            '${data.totalCows}',
            PhosphorIconsRegular.heartStraight,
            const Color(0xFF10B981),
          ),
          _KpiSpec(
            'Sheds Covered',
            '${data.sheds.length}',
            PhosphorIconsRegular.barn,
            Colors.indigo,
          ),
        ], isDark),
        const SizedBox(height: 18),
        if (controller.groupByShed.value) ...[
          if (data.sheds.isEmpty)
            _buildEmptyState(isDark)
          else
            ...data.sheds.map((shedGroup) {
              final rows = shedGroup.rows
                  .where((r) => controller.matchesSearch(
                      r.tagId, r.calfName, r.cattleId, r.cowId))
                  .toList();
              if (rows.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildShedSectionCard(
                  title: shedGroup.displayTitle,
                  count: rows.length,
                  isDark: isDark,
                  child: _buildPregnancyTable(context, rows),
                ),
              );
            }),
        ] else if (filteredRows.isEmpty)
          _buildEmptyState(isDark)
        else
          _buildTableContainer(
            isDark: isDark,
            child: _buildPregnancyTable(context, filteredRows),
          ),
      ],
    );
  }

  Widget _buildPregnancyTable(
    BuildContext context,
    List<CowPregnantReportRow> rows,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false,
        headingRowHeight: 44,
        dataRowMinHeight: 48,
        dataRowMaxHeight: 60,
        columnSpacing: 22,
        columns: const [
          DataColumn(label: Text('SL No')),
          DataColumn(label: Text('Tag ID')),
          DataColumn(label: Text('Name')),
          DataColumn(label: Text('Type')),
          DataColumn(label: Text('Shed')),
          DataColumn(label: Text('Breeding Status')),
          DataColumn(label: Text('Preg Date')),
          DataColumn(label: Text('Preg Time')),
        ],
        rows: rows.asMap().entries.map((entry) {
          final idx = entry.key;
          final r = entry.value;
          final sl = r.slNo > 0 ? r.slNo : idx + 1;
          return DataRow(
            onSelectChanged: (_) => _openDetailForCowId(context, r.cowId),
            cells: [
              DataCell(Text('$sl')),
              DataCell(
                Text(
                  _dash(r.tagId),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              DataCell(Text(_dash(r.calfName))),
              DataCell(Text(_dash(r.type?.typeName ?? ''))),
              DataCell(Text(_formatShed(r.shed))),
              DataCell(Text(_dash(r.breedingStatus))),
              DataCell(Text(_dash(r.pregDate))),
              DataCell(Text(_dash(r.pregTime))),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ===========================================================================
  // TAB 3: DELIVERY REPORT
  // ===========================================================================
  Widget _buildDeliveryTab(BuildContext context, bool isDark) {
    final data = controller.deliveryReport.value;
    if (data == null) return _buildEmptyState(isDark);

    final filteredRows = data.rows
        .where((r) => controller.matchesSearch(
            r.tagId, r.calfName, r.cattleId, r.cowId))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildKpiGrid([
          _KpiSpec(
            'Total Cows Delivered',
            '${data.totalCows}',
            PhosphorIconsRegular.cow,
            AppColors.primary,
          ),
          _KpiSpec(
            'Total Deliveries',
            '${data.totalDeliveries}',
            PhosphorIconsRegular.sparkle,
            const Color(0xFF0D9488),
          ),
        ], isDark),
        const SizedBox(height: 18),
        if (controller.groupByShed.value) ...[
          if (data.sheds.isEmpty)
            _buildEmptyState(isDark)
          else
            ...data.sheds.map((shedGroup) {
              final rows = shedGroup.rows
                  .where((r) => controller.matchesSearch(
                      r.tagId, r.calfName, r.cattleId, r.cowId))
                  .toList();
              if (rows.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildShedSectionCard(
                  title: shedGroup.displayTitle,
                  count: rows.length,
                  isDark: isDark,
                  child: _buildDeliveryTable(context, rows),
                ),
              );
            }),
        ] else if (filteredRows.isEmpty)
          _buildEmptyState(isDark)
        else
          _buildTableContainer(
            isDark: isDark,
            child: _buildDeliveryTable(context, filteredRows),
          ),
      ],
    );
  }

  Widget _buildDeliveryTable(
    BuildContext context,
    List<DeliveryReportRow> rows,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false,
        headingRowHeight: 44,
        dataRowMinHeight: 50,
        dataRowMaxHeight: 68,
        columnSpacing: 20,
        columns: const [
          DataColumn(label: Text('SL No')),
          DataColumn(label: Text('Tag ID')),
          DataColumn(label: Text('Name')),
          DataColumn(label: Text('Type')),
          DataColumn(label: Text('Shed')),
          DataColumn(label: Text('Breeding Status')),
          DataColumn(label: Text('Last Delivery Date')),
          DataColumn(label: Text('Delivery Time')),
          DataColumn(label: Text('Deliveries')),
          DataColumn(label: Text('Calves')),
        ],
        rows: rows.asMap().entries.map((entry) {
          final idx = entry.key;
          final r = entry.value;
          final sl = r.slNo > 0 ? r.slNo : idx + 1;
          final calvesSummary = r.calves.isEmpty
              ? '—'
              : r.calves
                  .map((c) =>
                      '${c.tagId.isNotEmpty ? c.tagId : c.calfName} (${c.gender.isNotEmpty ? c.gender : '?'})')
                  .join(', ');

          return DataRow(
            onSelectChanged: (_) => _openDetailForCowId(context, r.cowId),
            cells: [
              DataCell(Text('$sl')),
              DataCell(
                Text(
                  _dash(r.tagId),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              DataCell(Text(_dash(r.calfName))),
              DataCell(Text(_dash(r.type?.typeName ?? ''))),
              DataCell(Text(_formatShed(r.shed))),
              DataCell(Text(_dash(r.breedingStatus))),
              DataCell(Text(_dash(r.lastDeliveryDate))),
              DataCell(Text(_dash(r.deliveryTime))),
              DataCell(
                Text(
                  '${r.totalDeliveries}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              DataCell(
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    calvesSummary,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ===========================================================================
  // TAB 4: ABORTION REPORT
  // ===========================================================================
  Widget _buildAbortionTab(BuildContext context, bool isDark) {
    final data = controller.abortionReport.value;
    if (data == null) return _buildEmptyState(isDark);

    final filteredRows = data.rows
        .where((r) => controller.matchesSearch(
            r.tagId, r.calfName, r.cattleId, r.cowId))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildKpiGrid([
          _KpiSpec(
            'Total Cows Affected',
            '${data.totalCows}',
            PhosphorIconsRegular.cow,
            AppColors.primary,
          ),
          _KpiSpec(
            'Total Abortions',
            '${data.totalAbortions}',
            PhosphorIconsRegular.prohibit,
            const Color(0xFFEA580C),
          ),
        ], isDark),
        const SizedBox(height: 18),
        if (controller.groupByShed.value) ...[
          if (data.sheds.isEmpty)
            _buildEmptyState(isDark)
          else
            ...data.sheds.map((shedGroup) {
              final rows = shedGroup.rows
                  .where((r) => controller.matchesSearch(
                      r.tagId, r.calfName, r.cattleId, r.cowId))
                  .toList();
              if (rows.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildShedSectionCard(
                  title: shedGroup.displayTitle,
                  count: rows.length,
                  isDark: isDark,
                  child: _buildAbortionTable(context, rows),
                ),
              );
            }),
        ] else if (filteredRows.isEmpty)
          _buildEmptyState(isDark)
        else
          _buildTableContainer(
            isDark: isDark,
            child: _buildAbortionTable(context, filteredRows),
          ),
      ],
    );
  }

  Widget _buildAbortionTable(
    BuildContext context,
    List<AbortionReportRow> rows,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false,
        headingRowHeight: 44,
        dataRowMinHeight: 50,
        dataRowMaxHeight: 68,
        columnSpacing: 20,
        columns: const [
          DataColumn(label: Text('SL No')),
          DataColumn(label: Text('Tag ID')),
          DataColumn(label: Text('Name')),
          DataColumn(label: Text('Type')),
          DataColumn(label: Text('Shed')),
          DataColumn(label: Text('Breeding Status')),
          DataColumn(label: Text('Last Abortion Date')),
          DataColumn(label: Text('Reason')),
          DataColumn(label: Text('Abortions')),
        ],
        rows: rows.asMap().entries.map((entry) {
          final idx = entry.key;
          final r = entry.value;
          final sl = r.slNo > 0 ? r.slNo : idx + 1;
          return DataRow(
            onSelectChanged: (_) => _openDetailForCowId(context, r.cowId),
            cells: [
              DataCell(Text('$sl')),
              DataCell(
                Text(
                  _dash(r.tagId),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              DataCell(Text(_dash(r.calfName))),
              DataCell(Text(_dash(r.type?.typeName ?? ''))),
              DataCell(Text(_formatShed(r.shed))),
              DataCell(Text(_dash(r.breedingStatus))),
              DataCell(
                Text(
                  _dash(r.lastAbortionDate),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFEA580C),
                  ),
                ),
              ),
              DataCell(
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    _dash(r.lastAbortionReason),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
              ),
              DataCell(
                Text(
                  '${r.totalAbortions}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFEA580C),
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ===========================================================================
  // HELPERS
  // ===========================================================================
  Future<void> _openDetailForCowId(BuildContext context, String cowId) async {
    if (cowId.trim().isEmpty) return;
    final detail = await controller.fetchSingleCowDetail(cowId);
    if (detail != null && context.mounted) {
      ReproductionCowDetailDialog.show(context, detail);
    }
  }

  Widget _buildKpiGrid(List<_KpiSpec> items, bool isDark) {
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: items.map((item) {
        return Container(
          width: 220,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: item.color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.value,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTableContainer({required bool isDark, required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: child,
    );
  }

  Widget _buildShedSectionCard({
    required String title,
    required int count,
    required bool isDark,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
            ),
            child: Row(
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
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count cows',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        children: [
          Icon(
            PhosphorIconsRegular.clipboardText,
            size: 44,
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
          ),
          const SizedBox(height: 12),
          const Text(
            'No records found',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Try adjusting your filters or selecting a different date.',
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String message, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          const Icon(
            PhosphorIconsRegular.warningCircle,
            size: 44,
            color: AppColors.error,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: controller.fetchCurrentTabReport,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  static String _dash(String val) => val.trim().isEmpty ? '—' : val.trim();

  static String _formatShed(CowReportShedInfo? shed) {
    if (shed == null) return '—';
    if (shed.shedNumber.isNotEmpty && shed.shedName.isNotEmpty) {
      return 'Shed ${shed.shedNumber} (${shed.shedName})';
    }
    if (shed.shedNumber.isNotEmpty) return 'Shed ${shed.shedNumber}';
    if (shed.shedName.isNotEmpty) return shed.shedName;
    return '—';
  }
}

class _KpiSpec {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiSpec(this.label, this.value, this.icon, this.color);
}
