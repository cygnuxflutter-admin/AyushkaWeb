import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:ayushka/app/core/values/app_colors.dart';
import 'package:ayushka/app/core/widgets/custom_shimmer.dart';
import '../../controllers/milk_summary_controller.dart';
import '../../models/milk_matrix_model.dart';

/// 2-Tier Multi-Level Sticky Table with Frozen Left Columns (COW, TAG),
/// Synchronized Horizontal Scrolling, Comprehensive Column Sorting,
/// and a Soft, Elegant Luxury Palette (Zero Overflows).
class MilkMatrixTableWidget extends StatefulWidget {
  final MilkSummaryController controller;

  const MilkMatrixTableWidget({
    super.key,
    required this.controller,
  });

  @override
  State<MilkMatrixTableWidget> createState() => _MilkMatrixTableWidgetState();
}

class _MilkMatrixTableWidgetState extends State<MilkMatrixTableWidget> {
  // Dimensions
  static const double colSrNoWidth = 54.0;
  static const double colCowWidth = 135.0;
  static const double colTagWidth = 85.0;
  static const double frozenWidth = colSrNoWidth + colCowWidth + colTagWidth; // 274.0
  static const double shiftColWidth = 84.0;
  static const double dateGroupWidth = shiftColWidth * 3; // 252.0
  static const double dailyTotalColWidth = 95.0; // In Daily Totals mode: only 95px per day
  static const double grandTotalColWidth = 110.0;
  static const double varianceBeforeColWidth = 100.0;
  static const double varianceAfterColWidth = 100.0;
  static const double varianceDiffColWidth = 100.0;
  static const double varianceGroupWidth =
      varianceBeforeColWidth + varianceAfterColWidth + varianceDiffColWidth; // 300.0

  static const double tier1Height = 36.0;
  static const double tier2Height = 34.0;
  static const double totalHeaderHeight = tier1Height + tier2Height; // 70.0
  static const double rowHeight = 48.0;
  static const double footerHeight = 50.0;

  // Horizontal Scroll Controllers
  late final ScrollController _horizontalHeaderController;
  late final ScrollController _horizontalBodyController;
  late final ScrollController _horizontalFooterController;

  // Vertical Scroll Controller
  late final ScrollController _verticalScrollController;

  bool _isSyncingScroll = false;
  int? _hoveredRowIndex;

  @override
  void initState() {
    super.initState();
    _horizontalHeaderController = ScrollController();
    _horizontalBodyController = ScrollController();
    _horizontalFooterController = ScrollController();
    _verticalScrollController = ScrollController();

    // Link horizontal controllers
    _horizontalBodyController.addListener(_onBodyHorizontalScroll);
    _horizontalHeaderController.addListener(_onHeaderHorizontalScroll);
    _horizontalFooterController.addListener(_onFooterHorizontalScroll);
  }

  void _onBodyHorizontalScroll() {
    if (_isSyncingScroll) return;
    _isSyncingScroll = true;
    final offset = _horizontalBodyController.offset;
    if (_horizontalHeaderController.hasClients && _horizontalHeaderController.offset != offset) {
      _horizontalHeaderController.jumpTo(offset);
    }
    if (_horizontalFooterController.hasClients && _horizontalFooterController.offset != offset) {
      _horizontalFooterController.jumpTo(offset);
    }
    _isSyncingScroll = false;
  }

  void _onHeaderHorizontalScroll() {
    if (_isSyncingScroll) return;
    _isSyncingScroll = true;
    final offset = _horizontalHeaderController.offset;
    if (_horizontalBodyController.hasClients && _horizontalBodyController.offset != offset) {
      _horizontalBodyController.jumpTo(offset);
    }
    if (_horizontalFooterController.hasClients && _horizontalFooterController.offset != offset) {
      _horizontalFooterController.jumpTo(offset);
    }
    _isSyncingScroll = false;
  }

  void _onFooterHorizontalScroll() {
    if (_isSyncingScroll) return;
    _isSyncingScroll = true;
    final offset = _horizontalFooterController.offset;
    if (_horizontalBodyController.hasClients && _horizontalBodyController.offset != offset) {
      _horizontalBodyController.jumpTo(offset);
    }
    if (_horizontalHeaderController.hasClients && _horizontalHeaderController.offset != offset) {
      _horizontalHeaderController.jumpTo(offset);
    }
    _isSyncingScroll = false;
  }

  @override
  void dispose() {
    _horizontalBodyController.removeListener(_onBodyHorizontalScroll);
    _horizontalHeaderController.removeListener(_onHeaderHorizontalScroll);
    _horizontalFooterController.removeListener(_onFooterHorizontalScroll);

    _horizontalHeaderController.dispose();
    _horizontalBodyController.dispose();
    _horizontalFooterController.dispose();
    _verticalScrollController.dispose();
    super.dispose();
  }

  void _scrollToStart() {
    if (_horizontalBodyController.hasClients) {
      _horizontalBodyController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _scrollToToday() {
    if (_horizontalBodyController.hasClients) {
      _horizontalBodyController.animateTo(
        _horizontalBodyController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _scrollLeft() {
    if (_horizontalBodyController.hasClients) {
      final isDaily = widget.controller.isDailyTotalOnly;
      final step = isDaily ? dailyTotalColWidth : dateGroupWidth;
      final target = (_horizontalBodyController.offset - step).clamp(
        0.0,
        _horizontalBodyController.position.maxScrollExtent,
      );
      _horizontalBodyController.animateTo(
        target,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutQuad,
      );
    }
  }

  void _scrollRight() {
    if (_horizontalBodyController.hasClients) {
      final isDaily = widget.controller.isDailyTotalOnly;
      final step = isDaily ? dailyTotalColWidth : dateGroupWidth;
      final target = (_horizontalBodyController.offset + step).clamp(
        0.0,
        _horizontalBodyController.position.maxScrollExtent,
      );
      _horizontalBodyController.animateTo(
        target,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutQuad,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Obx(() {
      // 1. Loading State
      if (widget.controller.isLoading.value) {
        return _buildShimmerTable(isDark);
      }

      // 2. Error State
      if (widget.controller.errorMessage.value.isNotEmpty) {
        return _buildErrorState(widget.controller.errorMessage.value, isDark);
      }

      final data = widget.controller.rawMatrixData.value;
      final rows = widget.controller.filteredAndSortedRows;
      final dates = data?.dates ?? const [];
      final summary = widget.controller.activeSummary;

      // 3. Empty State
      if (data == null || dates.isEmpty || rows.isEmpty) {
        return _buildEmptyState(isDark);
      }

      final bool hasVariance = widget.controller.hasVarianceComparison;
      final double varianceWidth = hasVariance ? varianceGroupWidth : 0.0;
      final bool isDaily = widget.controller.isDailyTotalOnly;
      final double activeDateWidth = isDaily ? dailyTotalColWidth : dateGroupWidth;
      final double rightContentWidth =
          (dates.length * activeDateWidth) + varianceWidth + grandTotalColWidth;

      return Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.borderDark : const Color(0xFFD8E3D4),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // -----------------------------------------------------------------
            // TABLE TOP TOOLBAR: Info & Quick Horizontal Scroll Controls
            // -----------------------------------------------------------------
            _buildTableToolbar(rows.length, dates.length, isDark),

            // -----------------------------------------------------------------
            // TIER 1 & TIER 2 STICKY HEADERS
            // -----------------------------------------------------------------
            SizedBox(
              height: totalHeaderHeight,
              child: Row(
                children: [
                  // Frozen Left Headers (COW, TAG) - Zero Overflow Guaranteed
                  _buildFrozenLeftHeaders(isDark),

                  // Scrollable Right Headers (Dates, Shifts, Grand Total)
                  Expanded(
                    child: Scrollbar(
                      controller: _horizontalHeaderController,
                      thumbVisibility: false,
                      child: SingleChildScrollView(
                        controller: _horizontalHeaderController,
                        scrollDirection: Axis.horizontal,
                        physics: const ClampingScrollPhysics(),
                        child: SizedBox(
                          width: rightContentWidth,
                          height: totalHeaderHeight,
                          child: _buildRightHeaders(dates, isDark),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Container(
              height: 1,
              color: isDark ? AppColors.borderDark : const Color(0xFFD8E3D4),
            ),

            // -----------------------------------------------------------------
            // SCROLLABLE DATA ROWS (VERTICAL SCROLL)
            // -----------------------------------------------------------------
            Expanded(
              child: Scrollbar(
                controller: _verticalScrollController,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _verticalScrollController,
                  scrollDirection: Axis.vertical,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Frozen Left Column Rows
                      SizedBox(
                        width: frozenWidth,
                        child: _buildFrozenLeftRows(rows, isDark),
                      ),

                      // Frozen Divider Line
                      Container(
                        width: 1,
                        height: rows.length * rowHeight,
                        color: isDark ? AppColors.borderDark : const Color(0xFFD8E3D4),
                      ),

                      // Scrollable Right Column Rows
                      Expanded(
                        child: Scrollbar(
                          controller: _horizontalBodyController,
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            controller: _horizontalBodyController,
                            scrollDirection: Axis.horizontal,
                            physics: const ClampingScrollPhysics(),
                            child: SizedBox(
                              width: rightContentWidth,
                              child: _buildRightRows(rows, dates, isDark),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            Container(
              height: 1,
              color: isDark ? AppColors.borderDark : const Color(0xFFD8E3D4),
            ),

            // -----------------------------------------------------------------
            // STICKY BOTTOM SUMMARY FOOTER
            // -----------------------------------------------------------------
            SizedBox(
              height: footerHeight,
              child: Row(
                children: [
                  // Frozen Left Footer
                  _buildFrozenLeftFooter(summary, isDark),

                  // Scrollable Right Footer
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _horizontalFooterController,
                      scrollDirection: Axis.horizontal,
                      physics: const ClampingScrollPhysics(),
                      child: SizedBox(
                        width: rightContentWidth,
                        height: footerHeight,
                        child: _buildRightFooter(summary, dates, isDark),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  // ===========================================================================
  // TABLE TOOLBAR: INFO & HORIZONTAL QUICK NAVIGATION CONTROLS
  // ===========================================================================
  Widget _buildTableToolbar(int rowCount, int dateCount, bool isDark) {
    final bool isDaily = widget.controller.isDailyTotalOnly;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B2A1A) : const Color(0xFFF4F8F2),
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.borderDark : const Color(0xFFD8E3D4),
            width: 1,
          ),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: [
          // Left: Ledger Title & Info Badges
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  PhosphorIconsRegular.table,
                  size: 14,
                  color: AppColors.primary,
                ),
              ),
              Text(
                'Milk Ledger',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$rowCount Cows  •  $dateCount Days',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isDaily ? 'Daily Totals' : 'All Shifts (M/E)',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),

          // Right: Quick Scroll Navigation Controls
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Scroll:',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(width: 5),

              // Scroll to Start (Earliest Date)
              _buildNavButton(
                icon: PhosphorIconsRegular.caretDoubleLeft,
                tooltip: 'Scroll to earliest date (Start)',
                onTap: _scrollToStart,
                isDark: isDark,
              ),
              const SizedBox(width: 4),

              // Scroll Left (Previous Day)
              _buildNavButton(
                icon: PhosphorIconsRegular.caretLeft,
                tooltip: 'Scroll left',
                onTap: _scrollLeft,
                isDark: isDark,
              ),
              const SizedBox(width: 4),

              // Scroll Right (Next Day)
              _buildNavButton(
                icon: PhosphorIconsRegular.caretRight,
                tooltip: 'Scroll right',
                onTap: _scrollRight,
                isDark: isDark,
              ),
              const SizedBox(width: 6),

              // Today Jump Button (Highlighted with Accent)
              InkWell(
                onTap: _scrollToToday,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        PhosphorIconsRegular.calendarStar,
                        size: 13,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Today ⏩',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: isDark ? Colors.white10 : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isDark ? AppColors.borderDark : const Color(0xFFD0DCD0),
            ),
          ),
          child: Icon(
            icon,
            size: 13,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. FROZEN LEFT HEADERS (COW, TAG) - SOFT ELEGANT PALETTE & NO OVERFLOW
  // ===========================================================================
  Widget _buildFrozenLeftHeaders(bool isDark) {
    final bgColor = isDark ? const Color(0xFF223521) : const Color(0xFFE4EDE1);
    final borderColor = isDark ? AppColors.borderDark : const Color(0xFFC8D7C4);

    return Container(
      width: frozenWidth,
      height: totalHeaderHeight,
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          right: BorderSide(color: borderColor, width: 1.5),
        ),
      ),
      child: Row(
        children: [
          // SR NO Column Header
          SizedBox(
            width: colSrNoWidth,
            height: totalHeaderHeight,
            child: Center(
              child: Text(
                'SR NO',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white70 : const Color(0xFF1D321B),
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),

          // Divider
          Container(
            width: 1,
            height: totalHeaderHeight,
            color: borderColor,
          ),

          // COW Column Header (Spans both tiers)
          SizedBox(
            width: colCowWidth,
            height: totalHeaderHeight,
            child: _buildSortableHeaderCell(
              label: 'COW',
              subtitle: 'ID & Name',
              type: MilkSortColumnType.cow,
              isDark: isDark,
            ),
          ),

          // Divider
          Container(
            width: 1,
            height: totalHeaderHeight,
            color: borderColor,
          ),

          // TAG Column Header (Uses Expanded to prevent any sub-pixel overflow!)
          Expanded(
            child: SizedBox(
              height: totalHeaderHeight,
              child: _buildSortableHeaderCell(
                label: 'TAG',
                subtitle: 'Tag ID',
                type: MilkSortColumnType.tag,
                isDark: isDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. SCROLLABLE RIGHT HEADERS (2-TIER: DATES -> SHIFTS) - SOFT PALETTE
  // ===========================================================================
  Widget _buildRightHeaders(List<String> dates, bool isDark) {
    final bool isDaily = widget.controller.isDailyTotalOnly;
    final double activeDateWidth = isDaily ? dailyTotalColWidth : dateGroupWidth;
    final tier1Bg = isDark ? const Color(0xFF243823) : const Color(0xFFEAF1E7);
    final tier1Border = isDark ? const Color(0xFF334B31) : const Color(0xFFD4E2D1);
    final varianceTier1Bg = isDark ? const Color(0xFF263C25) : const Color(0xFFE3EDE0);
    final grandTotalTier1Bg = isDark ? const Color(0xFF1F331D) : const Color(0xFFE2EEDF);

    final bool hasVariance = widget.controller.hasVarianceComparison;
    final String latestDate = widget.controller.latestDate ?? '';
    final String previousDate = widget.controller.previousDate ?? '';
    final String todayDisplay = widget.controller.latestDateDisplay;
    final String yestDisplay = widget.controller.previousDateDisplay;

    return Column(
      children: [
        // ---------------------------------------------------------------------
        // TIER 1: Grouped Dates
        // ---------------------------------------------------------------------
        SizedBox(
          height: tier1Height,
          child: Row(
            children: [
              for (final dateStr in dates)
                Container(
                  width: activeDateWidth,
                  height: tier1Height,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tier1Bg,
                    border: Border(
                      right: BorderSide(color: tier1Border, width: 1),
                      bottom: BorderSide(color: tier1Border, width: 1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.calendarCheck,
                        size: 13,
                        color: isDark ? const Color(0xFF9ECE98) : const Color(0xFF4A7A43),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          _formatDisplayDate(dateStr, short: isDaily),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: isDaily ? 11.0 : 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFFF2F7EF) : const Color(0xFF20381C),
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Variance Group Tier 1 Header
              if (hasVariance)
                Container(
                  width: varianceGroupWidth,
                  height: tier1Height,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: varianceTier1Bg,
                    border: Border(
                      right: BorderSide(color: tier1Border, width: 1),
                      bottom: BorderSide(color: tier1Border, width: 1),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.trendUp,
                        size: 13,
                        color: isDark ? const Color(0xFFB5F4A8) : const Color(0xFF1E6316),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'VARIANCE ($todayDisplay vs $yestDisplay)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? const Color(0xFFB5F4A8) : const Color(0xFF1E6316),
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Grand Total Column Header Placeholder
              Container(
                width: grandTotalColWidth,
                height: tier1Height,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: grandTotalTier1Bg,
                  border: Border(
                    bottom: BorderSide(color: tier1Border, width: 1),
                  ),
                ),
                child: Text(
                  'OVERALL',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? const Color(0xFFB5F4A8) : const Color(0xFF1A5814),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),

        // ---------------------------------------------------------------------
        // TIER 2: Shifts (MORNING, EVENING, TOTAL) Under Each Date
        // ---------------------------------------------------------------------
        SizedBox(
          height: tier2Height,
          child: Row(
            children: [
              for (final dateStr in dates) ...[
                if (isDaily)
                  _buildSortableShiftCell(
                    width: dailyTotalColWidth,
                    label: 'TOTAL (L)',
                    date: dateStr,
                    type: MilkSortColumnType.dateTotal,
                    isDark: isDark,
                    isHighlight: true,
                  )
                else ...[
                  // MORNING
                  _buildSortableShiftCell(
                    width: shiftColWidth,
                    label: 'MORNING',
                    date: dateStr,
                    type: MilkSortColumnType.dateMorning,
                    isDark: isDark,
                  ),
                  // EVENING
                  _buildSortableShiftCell(
                    width: shiftColWidth,
                    label: 'EVENING',
                    date: dateStr,
                    type: MilkSortColumnType.dateEvening,
                    isDark: isDark,
                  ),
                  // TOTAL (soft mint highlight)
                  _buildSortableShiftCell(
                    width: shiftColWidth,
                    label: 'TOTAL',
                    date: dateStr,
                    type: MilkSortColumnType.dateTotal,
                    isDark: isDark,
                    isHighlight: true,
                  ),
                ],
              ],

              // Variance Sub-Headers (BEFORE, AFTER, DIFF)
              if (hasVariance) ...[
                _buildSortableShiftCell(
                  width: varianceBeforeColWidth,
                  label: 'BEFORE ($yestDisplay)',
                  date: previousDate,
                  type: MilkSortColumnType.dateTotal,
                  isDark: isDark,
                ),
                _buildSortableShiftCell(
                  width: varianceAfterColWidth,
                  label: 'AFTER ($todayDisplay)',
                  date: latestDate,
                  type: MilkSortColumnType.dateTotal,
                  isDark: isDark,
                ),
                _buildSortableShiftCell(
                  width: varianceDiffColWidth,
                  label: 'DIFF (+/-)',
                  type: MilkSortColumnType.dailyVariance,
                  isDark: isDark,
                  isHighlight: true,
                ),
              ],

              // TOTAL MILK (L) Tier 2 Header
              _buildSortableShiftCell(
                width: grandTotalColWidth,
                label: 'TOTAL (L)',
                type: MilkSortColumnType.totalMilk,
                isDark: isDark,
                isGrandTotal: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // SORTABLE HEADER CELL BUILDERS - SOFT COLORS & CRISP CONTRAST
  // ===========================================================================
  Widget _buildSortableHeaderCell({
    String? subtitle,
    required String label,
    required MilkSortColumnType type,
    required bool isDark,
  }) {
    return Obx(() {
      final sort = widget.controller.sortConfig.value;
      final bool isActive = sort.isCurrent(type: type);

      final textColor = isDark ? Colors.white : const Color(0xFF1E351B);
      final activeColor = isDark ? const Color(0xFFB5F4A8) : const Color(0xFF1E6316);

      return InkWell(
        onTap: () => widget.controller.toggleSort(type),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        color: isActive ? activeColor : textColor,
                        letterSpacing: 0.3,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9.0,
                          color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 3),
              Text(
                isActive ? sort.indicator : '⇅',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isActive ? activeColor : (isDark ? Colors.white24 : Colors.black26),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildSortableShiftCell({
    required double width,
    required String label,
    String? date,
    required MilkSortColumnType type,
    required bool isDark,
    bool isHighlight = false,
    bool isGrandTotal = false,
  }) {
    return Obx(() {
      final sort = widget.controller.sortConfig.value;
      final bool isActive = sort.isCurrent(type: type, targetDate: date);

      Color bgColor;
      Color textColor;
      Color borderColor = isDark ? const Color(0xFF334B31) : const Color(0xFFD4E2D1);

      if (isGrandTotal) {
        bgColor = isDark ? const Color(0xFF1F331D) : const Color(0xFFDCECD9);
        textColor = isDark ? const Color(0xFFB8EEAA) : const Color(0xFF144D10);
      } else if (isHighlight) {
        bgColor = isDark ? const Color(0xFF283D26) : const Color(0xFFE2EFE0);
        textColor = isDark ? const Color(0xFFB5F4A8) : const Color(0xFF1B5916);
      } else {
        bgColor = isDark ? const Color(0xFF213220) : const Color(0xFFF3F7F1);
        textColor = isDark ? const Color(0xFFD6E3D3) : const Color(0xFF384E33);
      }

      final activeColor = isDark ? const Color(0xFFC8F5B8) : const Color(0xFF175D12);

      return InkWell(
        onTap: () => widget.controller.toggleSort(type, targetDate: date),
        child: Container(
          width: width,
          height: tier2Height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bgColor,
            border: Border(
              right: BorderSide(color: borderColor, width: 0.8),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9.0,
                    fontWeight: (isHighlight || isGrandTotal || isActive)
                        ? FontWeight.w700
                        : FontWeight.w600,
                    color: isActive ? activeColor : textColor,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Text(
                isActive ? sort.indicator : '⇅',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: isActive ? activeColor : (isDark ? Colors.white24 : Colors.black26),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  // ===========================================================================
  // 3. FROZEN LEFT DATA ROWS (COW ID & NAME, TAG) - NO OVERFLOW
  // ===========================================================================
  Widget _buildFrozenLeftRows(List<MilkMatrixRow> rows, bool isDark) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++)
          _buildSingleLeftRow(rows[i], i, isDark),
      ],
    );
  }

  Widget _buildSingleLeftRow(MilkMatrixRow row, int index, bool isDark) {
    final bool isAlt = (index % 2 == 1);
    final bool isHovered = (_hoveredRowIndex == index);

    Color rowColor;
    if (isHovered) {
      rowColor = isDark
          ? AppColors.primary.withValues(alpha: 0.18)
          : const Color(0xFFEEF5EC);
    } else if (isAlt) {
      rowColor = isDark ? const Color(0xFF1B271B) : const Color(0xFFF9FBF8);
    } else {
      rowColor = isDark ? AppColors.surfaceDark : Colors.white;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredRowIndex = index),
      onExit: (_) => setState(() => _hoveredRowIndex = null),
      child: Container(
        height: rowHeight,
        decoration: BoxDecoration(
          color: rowColor,
          border: Border(
            bottom: BorderSide(
              color: isDark ? AppColors.borderDark : const Color(0xFFE4EDE1),
              width: 0.8,
            ),
          ),
        ),
        child: Row(
          children: [
            // SR NO Cell
            SizedBox(
              width: colSrNoWidth,
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ),

            // Divider
            Container(
              width: 1,
              height: rowHeight,
              color: isDark ? AppColors.borderDark : const Color(0xFFE4EDE1),
            ),

            // COW Cell (Cattle ID & Calf Name)
            SizedBox(
              width: colCowWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        PhosphorIconsRegular.cow,
                        size: 15,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.cattleId.isNotEmpty ? row.cattleId : '-',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (row.calfName.isNotEmpty)
                            Text(
                              row.calfName,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10,
                                color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Divider
            Container(
              width: 1,
              height: rowHeight,
              color: isDark ? AppColors.borderDark : const Color(0xFFE4EDE1),
            ),

            // TAG Cell (Expanded to fit exact remaining space without overflow!)
            Expanded(
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF263724) : const Color(0xFFEBF3E8),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    row.tagId.isNotEmpty ? '#${row.tagId}' : '-',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 4. SCROLLABLE RIGHT DATA ROWS (SHIFTS & TOTALS)
  // ===========================================================================
  Widget _buildRightRows(List<MilkMatrixRow> rows, List<String> dates, bool isDark) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++)
          _buildSingleRightRow(rows[i], dates, i, isDark),
      ],
    );
  }

  Widget _buildSingleRightRow(MilkMatrixRow row, List<String> dates, int index, bool isDark) {
    final bool isAlt = (index % 2 == 1);
    final bool isHovered = (_hoveredRowIndex == index);
    final bool hasVariance = widget.controller.hasVarianceComparison;
    final bool isDaily = widget.controller.isDailyTotalOnly;
    final String? latestDate = widget.controller.latestDate;
    final String? previousDate = widget.controller.previousDate;

    Color rowColor;
    if (isHovered) {
      rowColor = isDark
          ? AppColors.primary.withValues(alpha: 0.18)
          : const Color(0xFFEEF5EC);
    } else if (isAlt) {
      rowColor = isDark ? const Color(0xFF1B271B) : const Color(0xFFF9FBF8);
    } else {
      rowColor = isDark ? AppColors.surfaceDark : Colors.white;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredRowIndex = index),
      onExit: (_) => setState(() => _hoveredRowIndex = null),
      child: Container(
        height: rowHeight,
        decoration: BoxDecoration(
          color: rowColor,
          border: Border(
            bottom: BorderSide(
              color: isDark ? AppColors.borderDark : const Color(0xFFE4EDE1),
              width: 0.8,
            ),
          ),
        ),
        child: Row(
          children: [
            for (final dateStr in dates) ...[
              if (isDaily)
                _buildShiftDataCell(
                  width: dailyTotalColWidth,
                  val: row.getEntryForDate(dateStr).total,
                  isDark: isDark,
                  isTotal: true,
                )
              else ...[
                _buildShiftDataCell(
                  width: shiftColWidth,
                  val: row.getEntryForDate(dateStr).morning,
                  isDark: isDark,
                ),
                _buildShiftDataCell(
                  width: shiftColWidth,
                  val: row.getEntryForDate(dateStr).evening,
                  isDark: isDark,
                ),
                _buildShiftDataCell(
                  width: shiftColWidth,
                  val: row.getEntryForDate(dateStr).total,
                  isDark: isDark,
                  isTotal: true,
                ),
              ],
            ],

            // Day-over-Day Variance (Today vs Yesterday)
            if (hasVariance && latestDate != null && previousDate != null) ...[
              _buildShiftDataCell(
                width: varianceBeforeColWidth,
                val: row.getEntryForDate(previousDate).total,
                isDark: isDark,
              ),
              _buildShiftDataCell(
                width: varianceAfterColWidth,
                val: row.getEntryForDate(latestDate).total,
                isDark: isDark,
              ),
              _buildVarianceDiffCell(
                width: varianceDiffColWidth,
                diffVal: row.getDailyVariance(latestDate, previousDate),
                diffStr: row.formatDailyVariance(latestDate, previousDate),
                isDark: isDark,
              ),
            ],

            // Row Total Milk Badge
            Container(
              width: grandTotalColWidth,
              height: rowHeight,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF223620).withValues(alpha: 0.3)
                    : const Color(0xFFEAF4E8),
                border: Border(
                  left: BorderSide(
                    color: isDark ? AppColors.borderDark : const Color(0xFFDCEAD8),
                    width: 1,
                  ),
                ),
              ),
              child: Text(
                '${row.totalMilk.toStringAsFixed(1)} L',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? const Color(0xFF98E08C) : const Color(0xFF1D6318),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShiftDataCell({
    required double width,
    required double val,
    required bool isDark,
    bool isTotal = false,
  }) {
    final bool isZero = (val == 0.0);

    Color textColor;
    if (isTotal) {
      textColor = isDark ? const Color(0xFFB5F4A8) : const Color(0xFF1B5916);
    } else if (isZero) {
      textColor = isDark ? const Color(0xFF5A7259) : const Color(0xFFA2B3A0);
    } else {
      textColor = isDark ? AppColors.textPrimaryDark : const Color(0xFF1F2E1B);
    }

    return Container(
      width: width,
      height: rowHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isTotal
            ? (isDark
                ? const Color(0xFF213620).withValues(alpha: 0.3)
                : const Color(0xFFF1F8EE))
            : Colors.transparent,
        border: Border(
          right: BorderSide(
            color: isDark ? AppColors.borderDark : const Color(0xFFE4EDE1),
            width: 0.8,
          ),
        ),
      ),
      child: Text(
        val.toStringAsFixed(1),
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: isTotal ? FontWeight.w700 : (isZero ? FontWeight.w400 : FontWeight.w500),
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildVarianceDiffCell({
    required double width,
    required double diffVal,
    required String diffStr,
    required bool isDark,
  }) {
    final bool isPositive = (diffVal >= 0);
    final bool isZero = (diffVal.abs() < 0.001);

    Color badgeBg;
    Color textColor;
    if (isZero) {
      badgeBg = isDark ? Colors.white10 : const Color(0xFFF1F5F0);
      textColor = isDark ? Colors.white60 : const Color(0xFF5A6F56);
    } else if (isPositive) {
      badgeBg = isDark ? const Color(0xFF1E3C1B) : const Color(0xFFE8F6E6);
      textColor = isDark ? const Color(0xFF98E08C) : const Color(0xFF165F12);
    } else {
      badgeBg = isDark ? const Color(0xFF3C1D1B) : const Color(0xFFFCEBE9);
      textColor = isDark ? const Color(0xFFF87171) : const Color(0xFFC5221F);
    }

    return Container(
      width: width,
      height: rowHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDark
            ? (isPositive ? const Color(0xFF1F351D).withValues(alpha: 0.25) : const Color(0xFF351F1F).withValues(alpha: 0.2))
            : (isPositive ? const Color(0xFFF3F9F1) : const Color(0xFFFDF4F3)),
        border: Border(
          right: BorderSide(
            color: isDark ? AppColors.borderDark : const Color(0xFFE4EDE1),
            width: 0.8,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
        decoration: BoxDecoration(
          color: badgeBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          diffStr,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: textColor,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildFooterVarianceDiffCell({
    required double width,
    required double diffVal,
    required String diffStr,
    required bool isDark,
  }) {
    final bool isPositive = (diffVal >= 0);
    final bool isZero = (diffVal.abs() < 0.001);

    Color badgeBg;
    Color textColor;
    if (isZero) {
      badgeBg = isDark ? Colors.white12 : const Color(0xFFD6E3D3);
      textColor = isDark ? Colors.white70 : const Color(0xFF384E33);
    } else if (isPositive) {
      badgeBg = isDark ? const Color(0xFF244821) : const Color(0xFFC7E2C3);
      textColor = isDark ? const Color(0xFFB5F4A8) : const Color(0xFF10460C);
    } else {
      badgeBg = isDark ? const Color(0xFF4C211F) : const Color(0xFFF7CECB);
      textColor = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB71C1C);
    }

    return Container(
      width: width,
      height: footerHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF243B21) : const Color(0xFFD6E8D3),
        border: Border(
          right: BorderSide(
            color: isDark ? AppColors.borderDark : const Color(0xFFC7DBC4),
            width: 0.8,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
        decoration: BoxDecoration(
          color: badgeBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          diffStr,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: textColor,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 5. STICKY SUMMARY FOOTERS (LEFT & RIGHT) - SOFT ELEGANT GREEN PALETTE
  // ===========================================================================
  Widget _buildFrozenLeftFooter(MilkMatrixSummary summary, bool isDark) {
    final bgColor = isDark ? const Color(0xFF1E301D) : const Color(0xFFE2EEDF);
    final borderColor = isDark ? AppColors.borderDark : const Color(0xFFC4D8BF);

    return Container(
      width: frozenWidth,
      height: footerHeight,
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          right: BorderSide(color: borderColor, width: 1.5),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: colSrNoWidth + colCowWidth + 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  const Icon(
                    PhosphorIconsRegular.chartBar,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 5),
                  const Flexible(
                    child: Text(
                      'TOTAL YIELD',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: 1,
            height: footerHeight,
            color: borderColor,
          ),
          Expanded(
            child: Container(
              alignment: Alignment.center,
              child: Text(
                '${summary.totalCows} Cows',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : AppColors.textPrimaryLight,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRightFooter(MilkMatrixSummary summary, List<String> dates, bool isDark) {
    final bgColor = isDark ? const Color(0xFF1E301D) : const Color(0xFFE2EEDF);
    final bool hasVariance = widget.controller.hasVarianceComparison;
    final bool isDaily = widget.controller.isDailyTotalOnly;
    final String? latestDate = widget.controller.latestDate;
    final String? previousDate = widget.controller.previousDate;

    return Container(
      color: bgColor,
      child: Row(
        children: [
          for (final dateStr in dates) ...[
            if (isDaily)
              _buildFooterShiftCell(
                width: dailyTotalColWidth,
                val: summary.getDayTotal(dateStr).total,
                isDark: isDark,
                isTotal: true,
              )
            else ...[
              _buildFooterShiftCell(
                width: shiftColWidth,
                val: summary.getDayTotal(dateStr).morning,
                isDark: isDark,
              ),
              _buildFooterShiftCell(
                width: shiftColWidth,
                val: summary.getDayTotal(dateStr).evening,
                isDark: isDark,
              ),
              _buildFooterShiftCell(
                width: shiftColWidth,
                val: summary.getDayTotal(dateStr).total,
                isDark: isDark,
                isTotal: true,
              ),
            ],
          ],

          if (hasVariance && latestDate != null && previousDate != null) ...[
            _buildFooterShiftCell(
              width: varianceBeforeColWidth,
              val: summary.getDayTotal(previousDate).total,
              isDark: isDark,
            ),
            _buildFooterShiftCell(
              width: varianceAfterColWidth,
              val: summary.getDayTotal(latestDate).total,
              isDark: isDark,
            ),
            _buildFooterVarianceDiffCell(
              width: varianceDiffColWidth,
              diffVal: widget.controller.dayOverDayVariance,
              diffStr: widget.controller.dayOverDayVarianceFormatted,
              isDark: isDark,
            ),
          ],

          // Grand Total Footer
          Container(
            width: grandTotalColWidth,
            height: footerHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF22401F) : const Color(0xFFD1E7CD),
              border: Border(
                left: BorderSide(
                  color: isDark ? AppColors.borderDark : const Color(0xFFBDD8B8),
                  width: 1,
                ),
              ),
            ),
            child: Text(
              '${summary.totalMilk.toStringAsFixed(1)} L',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: isDark ? const Color(0xFFAEF1A0) : const Color(0xFF0F430A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterShiftCell({
    required double width,
    required double val,
    required bool isDark,
    bool isTotal = false,
  }) {
    return Container(
      width: width,
      height: footerHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isTotal
            ? (isDark ? const Color(0xFF243B21) : const Color(0xFFD6E8D3))
            : Colors.transparent,
        border: Border(
          right: BorderSide(
            color: isDark ? AppColors.borderDark : const Color(0xFFC7DBC4),
            width: 0.8,
          ),
        ),
      ),
      child: Text(
        val.toStringAsFixed(1),
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
          color: isTotal
              ? (isDark ? const Color(0xFFB5F4A8) : const Color(0xFF144D10))
              : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
        ),
      ),
    );
  }

  // ===========================================================================
  // 6. SHIMMER, EMPTY & ERROR STATES
  // ===========================================================================
  Widget _buildShimmerTable(bool isDark) {
    return Container(
      height: 420,
      padding: const EdgeInsets.all(20),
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
          CustomShimmer(
            child: ShimmerPlaceholder(
              width: double.infinity,
              height: totalHeaderHeight,
              borderRadius: 8,
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < 6; i++) ...[
            CustomShimmer(
              child: ShimmerPlaceholder(
                width: double.infinity,
                height: rowHeight - 8,
                borderRadius: 6,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Container(
      height: 340,
      padding: const EdgeInsets.all(32),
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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              PhosphorIconsRegular.dropHalf,
              size: 40,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No Milk Production Records Found',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'No records match the selected date range (${widget.controller.dateRangeDisplay}). Try switching to "Last 30 Days" or refreshing.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () => widget.controller.applyPreset('30_days'),
            icon: const Icon(PhosphorIconsRegular.calendarPlus, size: 16),
            label: const Text('Try Last 30 Days'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String errorMsg, bool isDark) {
    return Container(
      height: 320,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.3),
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, size: 44, color: AppColors.error),
          const SizedBox(height: 14),
          Text(
            'Error Loading Milk Matrix',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              errorMsg,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
              ),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: widget.controller.fetchMatrixData,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Retry Fetch'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDisplayDate(String rawDate, {bool short = false}) {
    try {
      final dt = DateTime.parse(rawDate.trim());
      return DateFormat(short ? 'dd MMM' : 'dd MMM yyyy').format(dt);
    } catch (_) {
      return rawDate;
    }
  }
}
