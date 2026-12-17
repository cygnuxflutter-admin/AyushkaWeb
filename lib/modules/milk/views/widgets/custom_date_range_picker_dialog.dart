import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:ayushka/app/core/values/app_colors.dart';

/// Web-grade Luxury Dual-Month Date Range Picker Dialog.
/// Features interactive side-by-side calendars, visual range highlights,
/// quick presets sidebar, real-time validation, and 30-day constraint enforcement.
class CustomDateRangePickerDialog extends StatefulWidget {
  final DateTime initialStartDate;
  final DateTime initialEndDate;
  final int maxDays;
  final DateTime? minDate;
  final DateTime? maxDate;

  const CustomDateRangePickerDialog({
    super.key,
    required this.initialStartDate,
    required this.initialEndDate,
    this.maxDays = 30,
    this.minDate,
    this.maxDate,
  });

  /// Static helper to show the dialog
  static Future<DateTimeRange?> show(
    BuildContext context, {
    required DateTime initialStartDate,
    required DateTime initialEndDate,
    int maxDays = 30,
  }) async {
    return showDialog<DateTimeRange>(
      context: context,
      barrierDismissible: true,
      builder: (context) => CustomDateRangePickerDialog(
        initialStartDate: initialStartDate,
        initialEndDate: initialEndDate,
        maxDays: maxDays,
        minDate: DateTime(2020, 1, 1),
        maxDate: DateTime.now(),
      ),
    );
  }

  @override
  State<CustomDateRangePickerDialog> createState() => _CustomDateRangePickerDialogState();
}

class _CustomDateRangePickerDialogState extends State<CustomDateRangePickerDialog> {
  late DateTime? _tempStartDate;
  late DateTime? _tempEndDate;
  DateTime? _hoveredDate;

  // Month navigation: shows month 1 (left) and month 2 (right = month 1 + 1)
  late DateTime _displayedMonth;

  String? _selectedPreset;

  @override
  void initState() {
    super.initState();
    _tempStartDate = DateTime(
      widget.initialStartDate.year,
      widget.initialStartDate.month,
      widget.initialStartDate.day,
    );
    _tempEndDate = DateTime(
      widget.initialEndDate.year,
      widget.initialEndDate.month,
      widget.initialEndDate.day,
    );

    // Default left month to the month of the start date (or previous month if both are in same month)
    final now = DateTime.now();
    final end = _tempEndDate ?? now;
    _displayedMonth = DateTime(end.year, end.month - 1, 1);
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  int get _selectedDaysCount {
    if (_tempStartDate == null) return 0;
    if (_tempEndDate == null) return 1;
    return _tempEndDate!.difference(_tempStartDate!).inDays + 1;
  }

  bool get _isRangeValid {
    if (_tempStartDate == null || _tempEndDate == null) return false;
    if (_tempStartDate!.isAfter(_tempEndDate!)) return false;
    final days = _tempEndDate!.difference(_tempStartDate!).inDays + 1;
    return days >= 1 && days <= widget.maxDays;
  }

  void _onDateTapped(DateTime date) {
    if (date.isAfter(_today)) return; // Future date blocked

    setState(() {
      _selectedPreset = null;

      if (_tempStartDate == null || (_tempStartDate != null && _tempEndDate != null)) {
        // Step 1: Start new range
        _tempStartDate = date;
        _tempEndDate = null;
      } else {
        // Step 2: Complete range
        if (date.isBefore(_tempStartDate!)) {
          // Clicked an earlier date: swap
          _tempEndDate = _tempStartDate;
          _tempStartDate = date;
        } else {
          _tempEndDate = date;
        }

        // Enforce max 30 days
        final days = _tempEndDate!.difference(_tempStartDate!).inDays + 1;
        if (days > widget.maxDays) {
          // Auto-clamp to maxDays
          _tempEndDate = _tempStartDate!.add(Duration(days: widget.maxDays - 1));
        }
      }
    });
  }

  void _applyPreset(String preset) {
    setState(() {
      _selectedPreset = preset;
      final today = _today;

      switch (preset) {
        case 'today':
          _tempStartDate = today;
          _tempEndDate = today;
          break;
        case 'yesterday':
          final yest = today.subtract(const Duration(days: 1));
          _tempStartDate = yest;
          _tempEndDate = yest;
          break;
        case '7_days':
          _tempStartDate = today.subtract(const Duration(days: 6));
          _tempEndDate = today;
          break;
        case '15_days':
          _tempStartDate = today.subtract(const Duration(days: 14));
          _tempEndDate = today;
          break;
        case '30_days':
          _tempStartDate = today.subtract(const Duration(days: 29));
          _tempEndDate = today;
          break;
        case 'this_month':
          _tempStartDate = DateTime(today.year, today.month, 1);
          _tempEndDate = today;
          break;
        case 'last_month':
          final lastMonthFirst = DateTime(today.year, today.month - 1, 1);
          final lastMonthLast = DateTime(today.year, today.month, 0);
          final days = lastMonthLast.difference(lastMonthFirst).inDays + 1;
          if (days > widget.maxDays) {
            _tempStartDate = lastMonthLast.subtract(Duration(days: widget.maxDays - 1));
            _tempEndDate = lastMonthLast;
          } else {
            _tempStartDate = lastMonthFirst;
            _tempEndDate = lastMonthLast;
          }
          break;
      }

      if (_tempEndDate != null) {
        _displayedMonth = DateTime(_tempEndDate!.year, _tempEndDate!.month - 1, 1);
      }
    });
  }

  void _prevMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isLargeScreen = constraints.maxWidth >= 780;

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isLargeScreen ? 880 : 440,
              maxHeight: 680,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // -------------------------------------------------------------
                // 1. TOP HEADER BAR
                // -------------------------------------------------------------
                _buildDialogHeader(isDark),

                const Divider(height: 1, thickness: 1, color: AppColors.borderLight),

                // -------------------------------------------------------------
                // 2. MAIN BODY: PRESETS SIDEBAR + CALENDAR(S)
                // -------------------------------------------------------------
                Flexible(
                  child: SingleChildScrollView(
                    child: isLargeScreen
                        ? IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Left Presets Sidebar
                                SizedBox(
                                  width: 170,
                                  child: _buildPresetsSidebar(isDark),
                                ),

                                const VerticalDivider(
                                  width: 1,
                                  thickness: 1,
                                  color: AppColors.borderLight,
                                ),

                                // Right Dual-Month Calendar
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: _buildDualMonthCalendar(isDark),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildHorizontalPresets(isDark),
                              const Divider(height: 1, color: AppColors.borderLight),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: _buildSingleMonthCalendar(_displayedMonth, isDark),
                              ),
                            ],
                          ),
                  ),
                ),

                const Divider(height: 1, thickness: 1, color: AppColors.borderLight),

                // -------------------------------------------------------------
                // 3. BOTTOM FOOTER & ACTIONS
                // -------------------------------------------------------------
                _buildDialogFooter(isDark),
              ],
            ),
          );
        },
      ),
    );
  }

  // ===========================================================================
  // 1. DIALOG TOP HEADER
  // ===========================================================================
  Widget _buildDialogHeader(bool isDark) {
    final startStr = _tempStartDate != null ? DateFormat('dd MMM yyyy').format(_tempStartDate!) : 'Start Date';
    final endStr = _tempEndDate != null ? DateFormat('dd MMM yyyy').format(_tempEndDate!) : 'End Date';
    final days = _selectedDaysCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          // Title & Icon
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  PhosphorIconsRegular.calendarBlank,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Date Range',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    'Maximum range allowed is 30 days',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Date Range Summary Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                Text(
                  startStr,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _tempStartDate != null ? AppColors.primary : AppColors.textMutedLight,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.primary),
                ),
                Text(
                  endStr,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _tempEndDate != null ? AppColors.primary : AppColors.textMutedLight,
                  ),
                ),
                if (_tempStartDate != null && _tempEndDate != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$days Days',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. PRESETS SIDEBAR
  // ===========================================================================
  Widget _buildPresetsSidebar(bool isDark) {
    final presets = [
      {'key': '7_days', 'label': 'Last 7 Days', 'icon': PhosphorIconsRegular.clockCounterClockwise},
      {'key': '15_days', 'label': 'Last 15 Days', 'icon': PhosphorIconsRegular.clock},
      {'key': '30_days', 'label': 'Last 30 Days', 'icon': PhosphorIconsRegular.calendar},
      {'key': 'this_month', 'label': 'This Month', 'icon': PhosphorIconsRegular.calendarCheck},
      {'key': 'last_month', 'label': 'Last Month', 'icon': PhosphorIconsRegular.calendarDots},
      {'key': 'today', 'label': 'Today', 'icon': PhosphorIconsRegular.sun},
      {'key': 'yesterday', 'label': 'Yesterday', 'icon': PhosphorIconsRegular.moon},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      color: isDark ? const Color(0xFF192518) : const Color(0xFFFBFDF9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Text(
              'QUICK PRESETS',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
              ),
            ),
          ),
          const SizedBox(height: 6),
          for (final p in presets)
            _buildPresetItem(
              key: p['key'] as String,
              label: p['label'] as String,
              icon: p['icon'] as IconData,
              isDark: isDark,
            ),
        ],
      ),
    );
  }

  Widget _buildPresetItem({
    required String key,
    required String label,
    required IconData icon,
    required bool isDark,
  }) {
    final isSelected = (_selectedPreset == key);

    return InkWell(
      onTap: () => _applyPreset(key),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        margin: const EdgeInsets.only(bottom: 3),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppColors.textSecondaryDark : AppColors.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? Colors.white
                      : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalPresets(bool isDark) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          _buildCompactPresetPill('7_days', 'Last 7 Days', isDark),
          const SizedBox(width: 6),
          _buildCompactPresetPill('15_days', 'Last 15 Days', isDark),
          const SizedBox(width: 6),
          _buildCompactPresetPill('30_days', 'Last 30 Days', isDark),
          const SizedBox(width: 6),
          _buildCompactPresetPill('this_month', 'This Month', isDark),
        ],
      ),
    );
  }

  Widget _buildCompactPresetPill(String key, String label, bool isDark) {
    final isSelected = (_selectedPreset == key);
    return InkWell(
      onTap: () => _applyPreset(key),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : (isDark ? AppColors.cardDark : AppColors.backgroundLight),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 3. DUAL-MONTH CALENDAR (SIDE BY SIDE)
  // ===========================================================================
  Widget _buildDualMonthCalendar(bool isDark) {
    final month1 = _displayedMonth;
    final month2 = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 1);

    return Column(
      children: [
        // Navigation Header (Previous Month / Month Titles / Next Month)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left Chevron
            IconButton(
              onPressed: _prevMonth,
              icon: const Icon(Icons.chevron_left_rounded, size: 24),
              tooltip: 'Previous Month',
            ),

            // Month Titles
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Center(
                      child: Text(
                        DateFormat('MMMM yyyy').format(month1),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Center(
                      child: Text(
                        DateFormat('MMMM yyyy').format(month2),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Right Chevron
            IconButton(
              onPressed: _nextMonth,
              icon: const Icon(Icons.chevron_right_rounded, size: 24),
              tooltip: 'Next Month',
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Two Calendars side-by-side
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildMonthGrid(month1, isDark)),
            const SizedBox(width: 24),
            Expanded(child: _buildMonthGrid(month2, isDark)),
          ],
        ),
      ],
    );
  }

  Widget _buildSingleMonthCalendar(DateTime month, bool isDark) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: _prevMonth,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Text(
              DateFormat('MMMM yyyy').format(month),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            IconButton(
              onPressed: _nextMonth,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildMonthGrid(month, isDark),
      ],
    );
  }

  // ===========================================================================
  // 4. MONTH GRID BUILDER (WEEKDAY HEADERS + DAY CELLS)
  // ===========================================================================
  Widget _buildMonthGrid(DateTime month, bool isDark) {
    const weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

    final int daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final int firstWeekday = DateTime(month.year, month.month, 1).weekday; // 1 = Mon, 7 = Sun
    final int leadingEmpty = firstWeekday - 1;

    final int totalCells = leadingEmpty + daysInMonth;
    final int rowsCount = (totalCells / 7).ceil();

    return Column(
      children: [
        // Weekday Headers
        Row(
          children: [
            for (final dayName in weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    dayName,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
                    ),
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 6),

        // Days Grid
        for (int r = 0; r < rowsCount; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              children: [
                for (int c = 0; c < 7; c++) ...[
                  Expanded(
                    child: _buildDayCell(
                      index: (r * 7) + c,
                      leadingEmpty: leadingEmpty,
                      daysInMonth: daysInMonth,
                      month: month,
                      isDark: isDark,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDayCell({
    required int index,
    required int leadingEmpty,
    required int daysInMonth,
    required DateTime month,
    required bool isDark,
  }) {
    final int dayNumber = index - leadingEmpty + 1;

    // Blank cell outside month bounds
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 36);
    }

    final date = DateTime(month.year, month.month, dayNumber);
    final isFuture = date.isAfter(_today);
    final isToday = (date.year == _today.year && date.month == _today.month && date.day == _today.day);

    // Range calculations
    final bool isStart = (_tempStartDate != null && _isSameDay(date, _tempStartDate!));
    final bool isEnd = (_tempEndDate != null && _isSameDay(date, _tempEndDate!));
    final bool isSingleDay = (isStart && isEnd);

    bool isInRange = false;
    if (_tempStartDate != null && _tempEndDate != null) {
      isInRange = date.isAfter(_tempStartDate!) && date.isBefore(_tempEndDate!);
    } else if (_tempStartDate != null && _hoveredDate != null && !_hoveredDate!.isBefore(_tempStartDate!)) {
      // Hover preview range
      final hoverDiff = _hoveredDate!.difference(_tempStartDate!).inDays + 1;
      if (hoverDiff <= widget.maxDays) {
        isInRange = date.isAfter(_tempStartDate!) && (date.isBefore(_hoveredDate!) || _isSameDay(date, _hoveredDate!));
      }
    }

    // Background decoration styling
    Color bgColor = Colors.transparent;
    BorderRadius? borderRadius;

    if (isSingleDay) {
      bgColor = AppColors.primary;
      borderRadius = BorderRadius.circular(18);
    } else if (isStart) {
      bgColor = AppColors.primary;
      borderRadius = const BorderRadius.only(
        topLeft: Radius.circular(18),
        bottomLeft: Radius.circular(18),
      );
    } else if (isEnd) {
      bgColor = AppColors.primary;
      borderRadius = const BorderRadius.only(
        topRight: Radius.circular(18),
        bottomRight: Radius.circular(18),
      );
    } else if (isInRange) {
      bgColor = isDark ? const Color(0xFF263C24) : const Color(0xFFE4F0E1);
      borderRadius = BorderRadius.zero;
    }

    // Text color
    Color textColor;
    if (isStart || isEnd) {
      textColor = Colors.white;
    } else if (isFuture) {
      textColor = isDark ? Colors.white12 : Colors.black12;
    } else if (isInRange) {
      textColor = isDark ? const Color(0xFFD6F5CE) : const Color(0xFF1F4818);
    } else {
      textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    }

    return MouseRegion(
      onEnter: (_) {
        if (!isFuture) {
          setState(() => _hoveredDate = date);
        }
      },
      onExit: (_) {
        setState(() => _hoveredDate = null);
      },
      cursor: isFuture ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      child: InkWell(
        onTap: isFuture ? null : () => _onDateTapped(date),
        child: Container(
          height: 36,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: borderRadius,
          ),
          alignment: Alignment.center,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '$dayNumber',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: (isStart || isEnd || isToday) ? FontWeight.w700 : FontWeight.w500,
                  color: textColor,
                ),
              ),
              if (isToday && !isStart && !isEnd)
                Positioned(
                  bottom: 4,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 5. DIALOG FOOTER & ACTIONS
  // ===========================================================================
  Widget _buildDialogFooter(bool isDark) {
    final days = _selectedDaysCount;
    final bool canApply = _isRangeValid;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          // Range validation status message
          Row(
            children: [
              Icon(
                canApply ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                size: 16,
                color: canApply ? AppColors.success : AppColors.warning,
              ),
              const SizedBox(width: 8),
              Text(
                canApply
                    ? '$days days selected (${DateFormat('dd MMM').format(_tempStartDate!)} – ${DateFormat('dd MMM').format(_tempEndDate!)})'
                    : (_tempStartDate != null
                        ? 'Click an end date (max ${widget.maxDays} days)'
                        : 'Click any date to start range'),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textPrimaryLight,
                ),
              ),
            ],
          ),

          // Action Buttons: Cancel & Apply
          Row(
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: canApply
                    ? () {
                        Navigator.of(context).pop(
                          DateTimeRange(
                            start: _tempStartDate!,
                            end: _tempEndDate!,
                          ),
                        );
                      }
                    : null,
                icon: const Icon(PhosphorIconsRegular.checkCircle, size: 16),
                label: const Text(
                  'Apply Date Range',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: isDark ? Colors.white12 : Colors.black12,
                  disabledForegroundColor: isDark ? Colors.white30 : Colors.black26,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
