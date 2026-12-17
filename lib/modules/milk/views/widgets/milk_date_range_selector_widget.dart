import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:ayushka/app/core/values/app_colors.dart';
import 'package:ayushka/app/core/widgets/custom_loader.dart';
import '../../controllers/milk_summary_controller.dart';
import 'custom_date_range_picker_dialog.dart';

/// Top Controls Bar featuring the Luxury Interactive Date Range Selector,
/// Period Nudge chevrons, Quick Presets, Search input, Refresh, and Excel Export.
class MilkDateRangeSelectorWidget extends StatelessWidget {
  final MilkSummaryController controller;

  const MilkDateRangeSelectorWidget({
    super.key,
    required this.controller,
  });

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
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              // Main Interactive Date Range Trigger Pill & Nudge Arrows
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Previous Period Nudge
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 20),
                    tooltip: 'Previous Period',
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      backgroundColor: isDark ? AppColors.cardDark : AppColors.backgroundLight,
                      side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                      tooltip: canNext ? 'Next Period' : 'Already at current period',
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        backgroundColor: isDark ? AppColors.cardDark : AppColors.backgroundLight,
                        side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: canNext ? controller.shiftNextPeriod : null,
                    );
                  }),
                ],
              ),

              // Quick Preset Chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildPresetChip('7_days', '7 Days', isDark),
                  _buildPresetChip('15_days', '15 Days', isDark),
                  _buildPresetChip('30_days', '30 Days', isDark),
                  _buildPresetChip('this_month', 'This Month', isDark),
                  _buildCalendarTriggerChip(context, isDark),
                ],
              ),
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
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search cow (001, Tag 01, Gauri)...',
                      hintStyle: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                      ),
                      prefixIcon: const Icon(
                        PhosphorIconsRegular.magnifyingGlass,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      suffixIcon: Obx(() {
                        if (controller.searchQuery.value.isEmpty) return const SizedBox.shrink();
                        return IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 16),
                          tooltip: 'Clear search',
                          onPressed: () => controller.searchQuery.value = '',
                        );
                      }),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                      filled: true,
                      fillColor: isDark ? AppColors.cardDark : AppColors.backgroundLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: isDark ? AppColors.borderDark : AppColors.borderLight,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: isDark ? AppColors.borderDark : AppColors.borderLight,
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
                            label: 'Daily Totals',
                            icon: PhosphorIconsRegular.chartBar,
                            isSelected: isDaily,
                            tooltip: 'Fit 7 days on screen (1 column per day, zero horizontal scroll)',
                            onTap: () => controller.setMatrixViewMode('total_only'),
                            isDark: isDark,
                          ),
                          _buildModePill(
                            label: 'All Shifts',
                            icon: PhosphorIconsRegular.clockAfternoon,
                            isSelected: !isDaily,
                            tooltip: 'Detailed breakdown (Morning, Evening, Total)',
                            onTap: () => controller.setMatrixViewMode('all_shifts'),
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
                          showCards ? PhosphorIconsRegular.eyeSlash : PhosphorIconsRegular.eye,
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
                              ? (isDark ? Colors.white70 : AppColors.textPrimaryLight)
                              : AppColors.primary,
                          side: BorderSide(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                          color: isDark ? AppColors.borderDark : AppColors.borderLight,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  }),

                  // Download Excel Button
                  Obx(() {
                    final bool isExporting = controller.isExporting.value;
                    return ElevatedButton.icon(
                      onPressed: isExporting ? null : controller.exportToExcel,
                      icon: isExporting
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(PhosphorIconsRegular.fileXls, size: 17),
                      label: Text(
                        isExporting ? 'Exporting...' : 'Download (.xlsx)',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E6930), // Excel theme emerald
                        foregroundColor: Colors.white,
                        elevation: 1,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
      final days = controller.endDate.value.difference(controller.startDate.value).inDays + 1;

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
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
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
                color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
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
                  : (isDark ? AppColors.textSecondaryDark : AppColors.textPrimaryLight),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildCalendarTriggerChip(BuildContext context, bool isDark) {
    return Obx(() {
      final isSelected = controller.selectedPreset.value == 'custom';

      return InkWell(
        onTap: () => _openCustomCalendarDialog(context),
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                PhosphorIconsRegular.calendarPlus,
                size: 14,
                color: isSelected
                    ? Colors.white
                    : (isDark ? AppColors.textSecondaryDark : AppColors.primary),
              ),
              const SizedBox(width: 6),
              Text(
                'Custom Calendar...',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? Colors.white
                      : (isDark ? AppColors.textSecondaryDark : AppColors.textPrimaryLight),
                ),
              ),
            ],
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
            color: isSelected
                ? AppColors.primary
                : Colors.transparent,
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
                    : (isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight),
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
                      : (isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
