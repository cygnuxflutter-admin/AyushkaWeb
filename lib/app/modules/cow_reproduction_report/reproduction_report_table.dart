import 'package:intl/intl.dart';

import '../../data/models/cow_pregnant_report_model.dart';
import '../../data/models/cow_reproduction_report_models.dart';

/// Column that can be shown, hidden and sorted in a report tab.
class ReportColumn {
  final String id;
  final String label;

  /// Relative width in the PDF. SR. No. has a fixed width instead.
  final double pdfFlex;

  const ReportColumn(this.id, this.label, {this.pdfFlex = 1.2});

  static const String srNoId = 'srNo';
  static const srNo = ReportColumn(srNoId, 'SR. No.');
  static const cowId = ReportColumn('cowId', 'Cow ID', pdfFlex: 1.1);
  static const name = ReportColumn('name', 'Name');
  static const type = ReportColumn('type', 'Type', pdfFlex: 1.3);
  static const shed = ReportColumn('shed', 'Shed', pdfFlex: 1.3);
  static const status =
      ReportColumn('status', 'Breeding Status', pdfFlex: 1.4);
  static const pregnant = ReportColumn('pregnant', 'Pregnant?', pdfFlex: 0.9);
  // Elapsed YY-MM-DD from the last pregnancy / delivery to the report date
  static const pregnantTime =
      ReportColumn('pregnantTime', 'Last Pregnancy Time');
  static const expectedDate = ReportColumn('expectedDate', 'Expected Calving');
  static const deliveryTime =
      ReportColumn('deliveryTime', 'Last Delivery Time');
  // Number of deliveries
  static const deliveries = ReportColumn('deliveries', 'Vetar', pdfFlex: 0.9);
  static const calves = ReportColumn('calves', 'Calves', pdfFlex: 1.8);
  static const abortionDate = ReportColumn('abortionDate', 'Abortion Date');
  static const abortionReason =
      ReportColumn('abortionReason', 'Abortion Reason', pdfFlex: 1.8);
  static const abortions =
      ReportColumn('abortions', 'Abortions', pdfFlex: 0.9);
}

class ReportSort {
  final String columnId;
  final bool ascending;

  const ReportSort(this.columnId, {this.ascending = true});
}

/// Columns and defaults of one report tab, in screen order.
class ReportTab {
  final String key;
  final String title;
  final List<ReportColumn> columns;
  final List<String> defaultColumnIds;
  final ReportSort? defaultSort;

  /// Prefix for the date range in the PDF; null if the tab has no date range.
  final String? dateRangeLabel;

  const ReportTab({
    required this.key,
    required this.title,
    required this.columns,
    required this.defaultColumnIds,
    this.defaultSort,
    this.dateRangeLabel,
  });

  static const List<ReportTab> all = [
    ReportTab(
      key: 'reproduction',
      title: 'Reproduction Report',
      columns: [
        ReportColumn.srNo,
        ReportColumn.cowId,
        ReportColumn.name,
        ReportColumn.type,
        ReportColumn.shed,
        ReportColumn.status,
        ReportColumn.pregnant,
        ReportColumn.pregnantTime,
        ReportColumn.expectedDate,
        ReportColumn.deliveryTime,
        ReportColumn.deliveries,
        ReportColumn.abortionDate,
        ReportColumn.abortionReason,
        ReportColumn.abortions,
      ],
      defaultColumnIds: [
        ReportColumn.srNoId,
        'cowId',
        'pregnantTime',
        'deliveryTime',
        'deliveries',
      ],
    ),
    ReportTab(
      key: 'pregnancy',
      title: 'Pregnancy Report',
      columns: [
        ReportColumn.srNo,
        ReportColumn.cowId,
        ReportColumn.name,
        ReportColumn.type,
        ReportColumn.shed,
        ReportColumn.status,
        ReportColumn.pregnantTime,
        ReportColumn.deliveries,
      ],
      defaultColumnIds: [
        ReportColumn.srNoId,
        'cowId',
        'type',
        'pregnantTime',
        'deliveries',
      ],
    ),
    ReportTab(
      key: 'delivery',
      title: 'Delivery Report',
      columns: [
        ReportColumn.srNo,
        ReportColumn.cowId,
        ReportColumn.name,
        ReportColumn.type,
        ReportColumn.shed,
        ReportColumn.status,
        ReportColumn.deliveryTime,
        ReportColumn.deliveries,
        ReportColumn.calves,
      ],
      defaultColumnIds: [
        ReportColumn.srNoId,
        'cowId',
        'deliveryTime',
        'deliveries',
      ],
      // Longest time since delivery first
      defaultSort: ReportSort('deliveryTime', ascending: false),
      dateRangeLabel: 'Delivery',
    ),
    ReportTab(
      key: 'abortion',
      title: 'Abortion Report',
      columns: [
        ReportColumn.srNo,
        ReportColumn.cowId,
        ReportColumn.name,
        ReportColumn.type,
        ReportColumn.shed,
        ReportColumn.status,
        ReportColumn.abortionDate,
        ReportColumn.abortionReason,
        ReportColumn.abortions,
      ],
      defaultColumnIds: [ReportColumn.srNoId, 'cowId', 'abortionDate'],
      dateRangeLabel: 'Abortion',
    ),
  ];
}

/// Text of a cell and the value it sorts by (null = blank, always last).
class ReportCell {
  final String text;
  final Comparable<dynamic>? sortValue;

  const ReportCell._(this.text, this.sortValue);

  factory ReportCell.text(String raw) {
    final value = raw.trim();
    return ReportCell._(value, value.isEmpty ? null : NaturalKey(value));
  }

  factory ReportCell.count(int value) => ReportCell._('$value', value);

  factory ReportCell.date(String raw) =>
      ReportCell._(formatReportDate(raw), parseReportDate(raw));
}

/// One cow, with the same shape for every tab.
class ReportRowData {
  final String cowId;
  final String tagId;
  final String cattleId;
  final String calfName;

  /// False for cows the tab has nothing to report on (e.g. never delivered).
  /// They stay on screen but are left out of the PDF.
  final bool hasRecord;

  /// Full detail, already loaded on the All-in-One tab only.
  final ReproductionReportRow? detail;
  final Map<String, ReportCell> _cells;

  ReportRowData._({
    required this.cowId,
    required this.tagId,
    required this.cattleId,
    required this.calfName,
    required CowReportTypeInfo? type,
    required CowReportShedInfo? shed,
    required String status,
    required Map<ReportColumn, ReportCell> cells,
    this.hasRecord = true,
    this.detail,
  }) : _cells = {
          ReportColumn.cowId.id:
              ReportCell.text(tagId.trim().isNotEmpty ? tagId : cattleId),
          ReportColumn.name.id: ReportCell.text(calfName),
          ReportColumn.type.id: ReportCell.text(type?.typeName ?? ''),
          ReportColumn.shed.id: ReportCell.text(_formatShed(shed)),
          ReportColumn.status.id: ReportCell.text(status),
          for (final e in cells.entries) e.key.id: e.value,
        };

  ReportCell cell(String columnId) =>
      _cells[columnId] ?? const ReportCell._('', null);

  factory ReportRowData.reproduction(ReproductionReportRow r) =>
      ReportRowData._(
        cowId: r.cowId,
        tagId: r.tagId,
        cattleId: r.cattleId,
        calfName: r.calfName,
        type: r.type,
        shed: r.shed,
        status: r.breedingStatus,
        detail: r,
        cells: {
          ReportColumn.pregnant:
              ReportCell.text(r.pregnancy.isPregnant ? 'Yes' : 'No'),
          ReportColumn.pregnantTime:
              ReportCell.text(r.pregnancy.lastPregnancyTime),
          ReportColumn.expectedDate:
              ReportCell.date(r.pregnancy.expectedCalvingDate),
          ReportColumn.deliveryTime: ReportCell.text(r.delivery.deliveryTime),
          ReportColumn.deliveries: ReportCell.count(r.delivery.totalDeliveries),
          ReportColumn.abortionDate:
              ReportCell.date(r.abortion.lastAbortionDate),
          ReportColumn.abortionReason:
              ReportCell.text(r.abortion.lastAbortionReason),
          ReportColumn.abortions: ReportCell.count(r.abortion.totalAbortions),
        },
      );

  factory ReportRowData.pregnancy(CowPregnantReportRow r) => ReportRowData._(
        cowId: r.cowId,
        tagId: r.tagId,
        cattleId: r.cattleId,
        calfName: r.calfName,
        type: r.type,
        shed: r.shed,
        status: r.breedingStatus,
        cells: {
          ReportColumn.pregnantTime: ReportCell.text(r.pregTime),
          ReportColumn.deliveries: ReportCell.count(r.totalDeliveries),
        },
      );

  factory ReportRowData.delivery(DeliveryReportRow r) => ReportRowData._(
        cowId: r.cowId,
        tagId: r.tagId,
        cattleId: r.cattleId,
        calfName: r.calfName,
        type: r.type,
        shed: r.shed,
        status: r.breedingStatus,
        hasRecord: r.totalDeliveries > 0,
        cells: {
          ReportColumn.deliveryTime: ReportCell.text(r.deliveryTime),
          ReportColumn.deliveries: ReportCell.count(r.vetar),
          ReportColumn.calves: ReportCell.text(
            r.calves
                .map((c) =>
                    '${c.tagId.isNotEmpty ? c.tagId : c.calfName} (${c.gender.isNotEmpty ? c.gender : '?'})')
                .join(', '),
          ),
        },
      );

  factory ReportRowData.abortion(AbortionReportRow r) => ReportRowData._(
        cowId: r.cowId,
        tagId: r.tagId,
        cattleId: r.cattleId,
        calfName: r.calfName,
        type: r.type,
        shed: r.shed,
        status: r.breedingStatus,
        hasRecord: r.totalAbortions > 0,
        cells: {
          ReportColumn.abortionDate: ReportCell.date(r.lastAbortionDate),
          ReportColumn.abortionReason: ReportCell.text(r.lastAbortionReason),
          ReportColumn.abortions: ReportCell.count(r.totalAbortions),
        },
      );
}

class ReportShedData {
  final String shedName;
  final String shedNumber;
  final List<ReportRowData> rows;

  const ReportShedData({
    this.shedName = '',
    this.shedNumber = '',
    this.rows = const [],
  });

  String get displayTitle => formatShedGroupTitle(shedNumber, shedName);
}

/// Loaded data of one tab.
class ReportData {
  final String gaushalaName;
  final String date;
  final List<ReportShedData> sheds;
  final List<ReportRowData> rows;

  const ReportData({
    this.gaushalaName = '',
    this.date = '',
    this.sheds = const [],
    this.rows = const [],
  });

  factory ReportData.reproduction(ReproductionReportResponse r) => ReportData(
        gaushalaName: r.gaushalaName,
        date: r.date,
        rows: r.rows.map(ReportRowData.reproduction).toList(),
        sheds: [
          for (final s in r.sheds)
            ReportShedData(
              shedName: s.shedName,
              shedNumber: s.shedNumber,
              rows: s.rows.map(ReportRowData.reproduction).toList(),
            ),
        ],
      );

  factory ReportData.pregnancy(CowPregnantReportModel r) => ReportData(
        gaushalaName: r.gaushalaName,
        date: r.date,
        rows: r.rows.map(ReportRowData.pregnancy).toList(),
        sheds: [
          for (final s in r.sheds)
            ReportShedData(
              shedName: s.shedName,
              shedNumber: s.shedNumber,
              rows: s.rows.map(ReportRowData.pregnancy).toList(),
            ),
        ],
      );

  factory ReportData.delivery(DeliveryReportResponse r) => ReportData(
        gaushalaName: r.gaushalaName,
        date: r.date,
        rows: r.rows.map(ReportRowData.delivery).toList(),
        sheds: [
          for (final s in r.sheds)
            ReportShedData(
              shedName: s.shedName,
              shedNumber: s.shedNumber,
              rows: s.rows.map(ReportRowData.delivery).toList(),
            ),
        ],
      );

  factory ReportData.abortion(AbortionReportResponse r) => ReportData(
        gaushalaName: r.gaushalaName,
        date: r.date,
        rows: r.rows.map(ReportRowData.abortion).toList(),
        sheds: [
          for (final s in r.sheds)
            ReportShedData(
              shedName: s.shedName,
              shedNumber: s.shedNumber,
              rows: s.rows.map(ReportRowData.abortion).toList(),
            ),
        ],
      );

  /// Keeps rows accepted by [test] and drops sheds left empty.
  ReportData where(bool Function(ReportRowData row) test) => ReportData(
        gaushalaName: gaushalaName,
        date: date,
        rows: rows.where(test).toList(),
        sheds: [
          for (final s in sheds)
            if (s.rows.any(test))
              ReportShedData(
                shedName: s.shedName,
                shedNumber: s.shedNumber,
                rows: s.rows.where(test).toList(),
              ),
        ],
      );
}

/// Row with the serial number to print next to it.
typedef NumberedRow = ({int srNo, ReportRowData row});

/// Sorts [rows] and numbers them from 1 in the resulting order.
///
/// Sorting by SR. No. itself keeps the original numbers, so descending runs
/// from the last number down to 1. Blank values are last in both directions
/// and ties keep the original order.
List<NumberedRow> arrangeRows(List<ReportRowData> rows, ReportSort? sort) {
  final List<NumberedRow> numbered = [
    for (int i = 0; i < rows.length; i++) (srNo: i + 1, row: rows[i]),
  ];
  if (sort == null) return numbered;
  if (sort.columnId == ReportColumn.srNoId) {
    return sort.ascending ? numbered : numbered.reversed.toList();
  }

  numbered.sort((a, b) {
    final va = a.row.cell(sort.columnId).sortValue;
    final vb = b.row.cell(sort.columnId).sortValue;
    if (va != null && vb != null) {
      final cmp = va.compareTo(vb);
      if (cmp != 0) return sort.ascending ? cmp : -cmp;
    } else if (va != null) {
      return -1;
    } else if (vb != null) {
      return 1;
    }
    return a.srNo.compareTo(b.srNo);
  });
  return [
    for (int i = 0; i < numbered.length; i++)
      (srNo: i + 1, row: numbered[i].row),
  ];
}

/// Strict yyyy-MM-dd parsing (an ISO time suffix is ignored). Rejects
/// impossible dates, which [DateTime.parse] would roll over.
DateTime? parseReportDate(String raw) {
  final match =
      RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:T.*)?$').firstMatch(raw.trim());
  if (match == null) return null;
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(int.parse(match.group(1)!), month, day);
  return date.month == month && date.day == day ? date : null;
}

/// yyyy-MM-dd to dd-MM-yyyy, or the original text if it is not a valid date.
String formatReportDate(String raw) {
  final date = parseReportDate(raw);
  return date == null ? raw.trim() : DateFormat('dd-MM-yyyy').format(date);
}

String _formatShed(CowReportShedInfo? shed) {
  if (shed == null) return '';
  if (shed.shedNumber.isNotEmpty && shed.shedName.isNotEmpty) {
    return 'Shed ${shed.shedNumber} (${shed.shedName})';
  }
  if (shed.shedNumber.isNotEmpty) return 'Shed ${shed.shedNumber}';
  return shed.shedName;
}

/// Case-insensitive text key that orders embedded numbers by value, so
/// "Cow 2" comes before "Cow 10".
class NaturalKey implements Comparable<NaturalKey> {
  final List<String> _parts;

  NaturalKey(String text)
      : _parts = RegExp(r'\d+|\D+')
            .allMatches(text.toLowerCase())
            .map((m) => m.group(0)!)
            .toList();

  @override
  int compareTo(NaturalKey other) {
    for (int i = 0; i < _parts.length && i < other._parts.length; i++) {
      final a = _parts[i];
      final b = other._parts[i];
      final na = int.tryParse(a);
      final nb = int.tryParse(b);
      final cmp = na != null && nb != null ? na.compareTo(nb) : a.compareTo(b);
      if (cmp != 0) return cmp;
    }
    return _parts.length.compareTo(other._parts.length);
  }
}
