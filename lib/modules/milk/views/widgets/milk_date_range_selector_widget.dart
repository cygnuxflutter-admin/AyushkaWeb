import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:ayushka/app/core/values/app_colors.dart';
import 'package:ayushka/app/core/widgets/custom_loader.dart';
import 'package:ayushka/app/data/models/shed_model.dart';
import '../../controllers/milk_summary_controller.dart';
import '../../models/milk_ledger_column.dart';
import 'custom_date_range_picker_dialog.dart';

/// Top Controls Bar featuring the Luxury Interactive Date Range Selector,
/// Period Nudge chevrons, Quick Presets, Search input, Refresh, and Excel Export.
class MilkDateRangeSelectorWidget extends StatelessWidget {
  final MilkSummaryController controller;

  const MilkDateRangeSelectorWidget({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // -------------------------------------------------------------------
          // ROW 1: Interactive Date Range Button + Period Nudge + Quick Presets
          // -------------------------------------------------------------------
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Previous Period Nudge
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 20),
                    tooltip: 'Previous Period',
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.cardDark
                          : AppColors.backgroundLight,
                      side: BorderSide(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: controller.shiftPreviousPeriod,
                  ),
                  const SizedBox(width: 6),

                  // Interactive Date Range Button
                  _buildInteractiveDateRangeButton(context, isDark),

                  const SizedBox(width: 6),

                  // Next Period Nudge
                  Obx(() {
                    final canNext = controller.canShiftNext;
                    return IconButton(
                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                      tooltip: canNext
                          ? 'Next Period'
                          : 'Already at current period',
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        backgroundColor: isDark
                            ? AppColors.cardDark
                            : AppColors.backgroundLight,
                        side: BorderSide(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: canNext ? controller.shiftNextPeriod : null,
                    );
                  }),
                ],
              ),
              _buildPresetChip('today', 'Today', isDark),
              _buildPresetChip('yesterday', 'Yesterday', isDark),
              _buildShedFilterDropdown(isDark),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: AppColors.dividerLight),
          const SizedBox(height: 14),

          // -------------------------------------------------------------------
          // ROW 2: Live Search Input + Refresh & Excel Download Buttons
          // -------------------------------------------------------------------
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              // Search Cattle Field
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340, minWidth: 220),
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    onChanged: (val) => controller.searchQuery.value = val,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search cow (001, Tag 01, Gauri)...',
                      hintStyle: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textMutedDark
                            : AppColors.textMutedLight,
                      ),
                      prefixIcon: const Icon(
                        PhosphorIconsRegular.magnifyingGlass,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      suffixIcon: Obx(() {
                        if (controller.searchQuery.value.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 16),
                          tooltip: 'Clear search',
                          onPressed: () => controller.searchQuery.value = '',
                        );
                      }),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
                      filled: true,
                      fillColor: isDark
                          ? AppColors.cardDark
                          : AppColors.backgroundLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Action Buttons: View Mode, Hide/Show Cards, Refresh & Download (.xlsx)
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // View Mode Toggle (Daily Totals vs All Shifts)
                  Obx(() {
                    final bool isDaily = controller.isDailyTotalOnly;
                    return Container(
                      height: 38,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.cardDark
                            : AppColors.backgroundLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildModePill(
                            label: 'Daily Totals',
                            icon: PhosphorIconsRegular.chartBar,
                            isSelected: isDaily,
                            tooltip:
                                'Fit 7 days on screen (1 column per day, zero horizontal scroll)',
                            onTap: () =>
                                controller.setMatrixViewMode('total_only'),
                            isDark: isDark,
                          ),
                          _buildModePill(
                            label: 'All Shifts',
                            icon: PhosphorIconsRegular.clockAfternoon,
                            isSelected: !isDaily,
                            tooltip:
                                'Detailed breakdown (Morning, Evening, Total)',
                            onTap: () =>
                                controller.setMatrixViewMode('all_shifts'),
                            isDark: isDark,
                          ),
                        ],
                      ),
                    );
                  }),

                  // Toggle KPI Metric Cards Button
                  Obx(() {
                    final bool showCards = controller.showKpiCards.value;
                    return Tooltip(
                      message: showCards
                          ? 'Hide metric cards to see more table rows without scrolling'
                          : 'Show metric cards',
                      child: OutlinedButton.icon(
                        onPressed: controller.toggleKpiCards,
                        icon: Icon(
                          showCards
                              ? PhosphorIconsRegular.eyeSlash
                              : PhosphorIconsRegular.eye,
                          size: 16,
                        ),
                        label: Text(
                          showCards ? 'Hide Cards' : 'Show Cards',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: showCards
                              ? (isDark
                                    ? Colors.white70
                                    : AppColors.textPrimaryLight)
                              : AppColors.primary,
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
                    );
                  }),

                  // Refresh Button
                  Obx(() {
                    final bool isBusy = controller.isLoading.value;
                    return OutlinedButton.icon(
                      onPressed: isBusy ? null : controller.fetchMatrixData,
                      icon: isBusy
                          ? const CustomInlineLoader(size: 15, strokeWidth: 2)
                          : const Icon(Icons.refresh_rounded, size: 17),
                      label: Text(
                        isBusy ? 'Refreshing...' : 'Refresh',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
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
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  }),

                  // Column chooser (preview + PDF)
                  _buildColumnsMenu(isDark),

                  // Morning / Evening shortcuts: tick or untick all their columns at once
                  Obx(() {
                    // Touch the reactive sources so the shortcuts follow every change.
                    controller.hiddenColumnKeys.length;
                    controller.matrixViewMode.value;
                    controller.rawMatrixData.value;
                    final bool morningOn = controller.isShiftSelected(
                      MilkLedgerShift.morning,
                    );
                    final bool eveningOn = controller.isShiftSelected(
                      MilkLedgerShift.evening,
                    );
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildShiftToggleButton(
                          label: 'Morning',
                          isSelected: morningOn,
                          icon: PhosphorIconsRegular.sunHorizon,
                          onTap: () => controller.toggleShiftColumns(
                            MilkLedgerShift.morning,
                          ),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 6),
                        _buildShiftToggleButton(
                          label: 'Evening',
                          isSelected: eveningOn,
                          icon: PhosphorIconsRegular.moonStars,
                          onTap: () => controller.toggleShiftColumns(
                            MilkLedgerShift.evening,
                          ),
                          isDark: isDark,
                        ),
                      ],
                    );
                  }),

                  // Download PDF Button
                  Obx(() {
                    final bool isExporting = controller.isExporting.value;
                    return ElevatedButton.icon(
                      onPressed: isExporting ? null : controller.exportToPdf,
                      icon: isExporting
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(PhosphorIconsRegular.filePdf, size: 17),
                      label: Text(
                        isExporting ? 'Exporting...' : 'Download PDF',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(
                          0xFF2E6930,
                        ), // Excel theme emerald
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

  // ===========================================================================
  // INTERACTIVE DATE RANGE BUTTON (OPENS LUXURY CALENDAR DIALOG)
  // ===========================================================================
  Widget _buildInteractiveDateRangeButton(BuildContext context, bool isDark) {
    return Obx(() {
      final s = DateFormat('dd MMM yyyy').format(controller.startDate.value);
      final e = DateFormat('dd MMM yyyy').format(controller.endDate.value);
      final days =
          controller.endDate.value
              .difference(controller.startDate.value)
              .inDays +
          1;

      return InkWell(
        onTap: () => _openCustomCalendarDialog(context),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  PhosphorIconsRegular.calendarBlank,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$s  –  $e',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$days Days',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_drop_down_rounded,
                size: 20,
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

  // ===========================================================================
  // PRESET CHIPS
  // ===========================================================================
  Widget _buildPresetChip(String presetKey, String label, bool isDark) {
    return Obx(() {
      final isSelected = controller.selectedPreset.value == presetKey;

      return InkWell(
        onTap: () => controller.applyPreset(presetKey),
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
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
    });
  }

  Widget _buildModePill({
    required String label,
    required IconData icon,
    required bool isSelected,
    required String tooltip,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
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
      ),
    );
  }

  // ===========================================================================
  // COLUMNS MENU: TICK / UNTICK PREVIEW COLUMNS (ALSO DECIDES PDF COLUMNS)
  // ===========================================================================
  Widget _buildColumnsMenu(bool isDark) {
    final mutedColor = isDark
        ? AppColors.textMutedDark
        : AppColors.textSecondaryLight;
    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;

    return Obx(() {
      // Rebuild (and refresh the open menu) whenever the selection or data changes.
      controller.hiddenColumnKeys.length;
      controller.matrixViewMode.value;
      controller.previousDayRows.value;
      final columns = controller.availableColumns;
      final visibleCount = columns
          .where((c) => !controller.isColumnHidden(c.key))
          .length;
      final int pdfSelected = controller.selectedDataColumnCount;
      final int pdfMax = controller.pdfMaxDataColumns;
      final bool pdfOver = pdfSelected > pdfMax;

      final List<Widget> items = [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
          child: Text(
            'SHOW COLUMNS',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: mutedColor,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: controller.showAllColumns,
                child: const Text(
                  'Select all',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              TextButton(
                onPressed: controller.hideAllColumns,
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                child: const Text(
                  'Clear all',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
          child: Text(
            pdfOver
                ? 'PDF: single table ($pdfSelected columns)'
                : 'PDF: side by side ($pdfSelected / $pdfMax columns)',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: pdfOver ? mutedColor : AppColors.primary,
            ),
          ),
        ),
        const Divider(height: 1),
      ];

      String? lastGroup;
      for (final col in columns) {
        if (col.group != lastGroup) {
          lastGroup = col.group;
          items.add(
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 2),
              child: Text(
                col.group,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: mutedColor,
                ),
              ),
            ),
          );
        }
        items.add(
          CheckboxMenuButton(
            value: !controller.isColumnHidden(col.key),
            closeOnActivate: false,
            onChanged: (_) => controller.toggleColumn(col.key),
            child: Text(
              col.label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                color: textColor,
              ),
            ),
          ),
        );
      }

      return MenuAnchor(
        style: MenuStyle(
          maximumSize: const WidgetStatePropertyAll(Size(300, 420)),
          backgroundColor: WidgetStatePropertyAll(
            isDark ? AppColors.cardDark : Colors.white,
          ),
        ),
        menuChildren: items,
        builder: (context, menuController, _) {
          return Tooltip(
            message: 'Choose which columns appear in the preview and the PDF',
            child: OutlinedButton.icon(
              onPressed: columns.isEmpty
                  ? null
                  : () => menuController.isOpen
                        ? menuController.close()
                        : menuController.open(),
              icon: const Icon(
                PhosphorIconsRegular.slidersHorizontal,
                size: 16,
              ),
              label: Text(
                'Columns ($visibleCount/${columns.length})',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark
                    ? Colors.white70
                    : AppColors.textPrimaryLight,
                side: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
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
          );
        },
      );
    });
  }

  Widget _buildShiftToggleButton({
    required String label,
    required bool isSelected,
    required IconData icon,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Tooltip(
      message: isSelected
          ? 'All $label columns shown in preview & PDF (click to hide them)'
          : 'Show all $label columns in preview & PDF',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.cardDark : AppColors.backgroundLight),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : (isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? Icons.check_circle_rounded : icon,
                size: 15,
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
                            ? AppColors.textSecondaryDark
                            : AppColors.textPrimaryLight),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShedFilterDropdown(bool isDark) {
    return Obx(() {
      final List<ShedModel> sheds = controller.availableSheds;
      final String? selected = controller.selectedShedNumber.value;
      final bool isFiltered = selected != null && selected.isNotEmpty;

      // Deduplicate by shedNumber/display so DropdownButton never has duplicate values
      final Map<String, String> shedLabels = <String, String>{};
      for (final shed in sheds) {
        final String value = shed.shedNumber.trim().isNotEmpty
            ? shed.shedNumber.trim()
            : shed.display;
        if (value.isEmpty || shedLabels.containsKey(value)) continue;
        final String name = shed.shedName.trim();
        final String label =
            (name.isNotEmpty && name.toUpperCase() != value.toUpperCase())
            ? '$value - $name'
            : value;
        shedLabels[value] = label;
      }

      final String? activeValue =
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
            width: isFiltered ? 1.2 : 1.0,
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
                icon: Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 20,
                  color: isFiltered
                      ? AppColors.primary
                      : (isDark
                            ? AppColors.textMutedDark
                            : AppColors.textSecondaryLight),
                ),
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
                    child: Text(
                      'All Sheds',
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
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
                onChanged: (val) => controller.setShedNumber(val),
              ),
            ),
            if (isFiltered) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: controller.clearShedFilter,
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

  Future<void> _openCustomCalendarDialog(BuildContext context) async {
    final pickedRange = await CustomDateRangePickerDialog.show(
      context,
      initialStartDate: controller.startDate.value,
      initialEndDate: controller.endDate.value,
      maxDays: 30,
    );

    if (pickedRange != null) {
      controller.setCustomDateRange(pickedRange.start, pickedRange.end);
    }
  }
}
