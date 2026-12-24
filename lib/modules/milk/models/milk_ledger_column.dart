import 'milk_matrix_model.dart';

enum MilkLedgerShift { morning, evening, total, none }

/// One selectable column of the Milk Ledger preview (and of the PDF export).
class MilkLedgerColumn {
  /// Stable key used to remember the user's selection.
  final String key;

  /// Group shown in the Columns menu, e.g. "24 Dec 2026", "Average".
  final String group;

  /// Column name inside its group, e.g. "Morning".
  final String label;

  /// Two-line header used in the PDF, e.g. "24-12-26\nMorning".
  final String pdfHeader;

  final MilkLedgerShift shift;

  /// Value of this column for a cow. Null for identity columns (Cow, Tag).
  final double Function(MilkMatrixRow row)? valueOf;

  /// When set, each value is coloured against this one (green above, red below),
  /// e.g. the previous day compared with the cow's average.
  final double Function(MilkMatrixRow row)? compareOf;

  /// Reference for the Total row when [compareOf] is set.
  final double? totalCompareValue;

  const MilkLedgerColumn({
    required this.key,
    required this.group,
    required this.label,
    required this.pdfHeader,
    this.shift = MilkLedgerShift.none,
    this.valueOf,
    this.compareOf,
    this.totalCompareValue,
  });

  bool get isIdentity => valueOf == null;

  static const String cowKey = 'cow';
  static const String tagKey = 'tag';

  static String dateKey(String date, MilkLedgerShift shift) =>
      'd:$date:${_s(shift)}';
  static String averageKey(MilkLedgerShift shift) => 'avg:${_s(shift)}';
  static String previousDayKey(MilkLedgerShift shift) => 'prev:${_s(shift)}';

  static String _s(MilkLedgerShift shift) {
    switch (shift) {
      case MilkLedgerShift.morning:
        return 'm';
      case MilkLedgerShift.evening:
        return 'e';
      case MilkLedgerShift.total:
        return 't';
      case MilkLedgerShift.none:
        return '-';
    }
  }

  static String shiftLabel(MilkLedgerShift shift) {
    switch (shift) {
      case MilkLedgerShift.morning:
        return 'Morning';
      case MilkLedgerShift.evening:
        return 'Evening';
      case MilkLedgerShift.total:
        return 'Total';
      case MilkLedgerShift.none:
        return '';
    }
  }

  static double shiftValue(MilkMatrixShiftEntry entry, MilkLedgerShift shift) {
    switch (shift) {
      case MilkLedgerShift.morning:
        return entry.morning;
      case MilkLedgerShift.evening:
        return entry.evening;
      case MilkLedgerShift.total:
      case MilkLedgerShift.none:
        return entry.total;
    }
  }
}
