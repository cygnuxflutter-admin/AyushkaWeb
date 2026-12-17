import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:ayushka/app/core/utils/file_download_helper.dart';
import '../models/milk_matrix_model.dart';

/// Client-Side PDF Exporter for Milk Production Report.
///
/// Generates an A4 Portrait printable two-table side-by-side PDF:
/// - Left Table: records 1..35
/// - Right Table: records 36..70
/// - Continues with the same 70-record layout on subsequent pages when > 70
/// - Displays only the selected shift columns (Morning, Evening, or both)
/// - Sorts descending by Morning Milk when Morning is selected (including
///   when both Morning and Evening are selected), or by Evening Milk when
///   only Evening is selected
/// - Displays Cow Count and selected shift totals aligned in the Total row
class MilkMatrixPdfExporter {
  MilkMatrixPdfExporter._();

  static const int recordsPerTable = 35;
  static const int recordsPerPage = recordsPerTable * 2; // 70

  // A4 Portrait: 595.28 x 841.89 pt. With 12 pt margins:
  // Printable width = 571.28 pt = 276 pt (Left) + 19.28 pt (Gap) + 276 pt (Right)
  // Printable height = 817.89 pt
  static const double _pageMargin = 12.0;
  static const double _tableWidth = 276.0;

  // 4-column widths (Morning + Evening) -> sum = 276 pt
  static const double _col4SrWidth = 38.0;
  static const double _col4TagWidth = 68.0;
  static const double _col4MorningWidth = 85.0;
  static const double _col4EveningWidth = 85.0;

  // 3-column widths (Morning only or Evening only) -> sum = 276 pt
  static const double _col3SrWidth = 44.0;
  static const double _col3TagWidth = 82.0;
  static const double _col3ShiftWidth = 150.0;

  static const double _dataFontSize = 15.5;
  static const double _dataRowHeight = 20.5;
  static const double _totalRowHeight = 22.0;

  static final PdfColor _titleBg = PdfColor.fromHex('#EDEDED');
  static final PdfColor _headerBg = PdfColor.fromHex('#F2F2F2');
  static final PdfColor _totalBg = PdfColor.fromHex('#F2F2F2');
  static final PdfColor _borderColor = PdfColor.fromHex('#333333');

  /// Exports the filtered milk records to an A4-formatted PDF report
  /// and triggers a client file download.
  static Future<void> exportToPdf({
    required List<MilkMatrixRow> rows,
    required List<String> dates,
    required MilkMatrixSummary summary,
    required String startDate,
    required String endDate,
    String? gaushalaName,
    String? shedNumber,
    String? shedName,
    bool includeMorning = true,
    bool includeEvening = false,
    String searchQuery = '',
  }) async {
    final Uint8List bytes = await generatePdfBytes(
      rows: rows,
      dates: dates,
      startDate: startDate,
      endDate: endDate,
      gaushalaName: gaushalaName,
      shedNumber: shedNumber,
      shedName: shedName,
      includeMorning: includeMorning,
      includeEvening: includeEvening,
      searchQuery: searchQuery,
    );

    final String safeStart = startDate.replaceAll(':', '-');
    final String safeEnd = endDate.replaceAll(':', '-');
    final String fileName = safeStart == safeEnd
        ? 'Milk_Summary_$safeStart.pdf'
        : 'Milk_Summary_${safeStart}_to_$safeEnd.pdf';

    await FileDownloadHelper.download(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'application/pdf',
    );
  }

  /// Generates A4 Portrait PDF bytes without mutating [rows].
  static Future<Uint8List> generatePdfBytes({
    required List<MilkMatrixRow> rows,
    required List<String> dates,
    required String startDate,
    required String endDate,
    String? gaushalaName,
    String? shedNumber,
    String? shedName,
    bool includeMorning = true,
    bool includeEvening = false,
    String searchQuery = '',
  }) async {
    if (!includeMorning && !includeEvening) {
      throw ArgumentError(
        'Please select at least one shift (Morning or Evening) to download the report.',
      );
    }

    final List<MilkReportRecord> records = prepareReportRecords(
      rows: rows,
      dates: dates,
      includeMorning: includeMorning,
      includeEvening: includeEvening,
      searchQuery: searchQuery,
    );

    final String reportTitle = resolveReportTitle(
      gaushalaName: gaushalaName,
      shedNumber: shedNumber,
      shedName: shedName,
    );
    final String dateLabel = _buildHeaderDateLabel(
      dates: dates,
      startDate: startDate,
      endDate: endDate,
    );
    final String morningHeader = '$dateLabel\nMorning';
    final String eveningHeader = '$dateLabel\nEvening';
    final double headerRowHeight = dateLabel.contains('\n') ? 42.0 : 36.0;

    double totalMorning = 0.0;
    double totalEvening = 0.0;
    for (final rec in records) {
      totalMorning += rec.morning;
      totalEvening += rec.evening;
    }
    totalMorning = _roundMilk(totalMorning);
    totalEvening = _roundMilk(totalEvening);

    final int pageCount =
        records.isEmpty ? 1 : (records.length / recordsPerPage).ceil();

    final pw.Document pdf = pw.Document(
      title: reportTitle,
      author: 'Ayushka Dairy & Livestock Management',
    );

    for (int pageIdx = 0; pageIdx < pageCount; pageIdx++) {
      final int pageStart = pageIdx * recordsPerPage;
      final int pageEnd = (pageStart + recordsPerPage) < records.length
          ? pageStart + recordsPerPage
          : records.length;
      final List<MilkReportRecord> pageRecords = pageStart < pageEnd
          ? records.sublist(pageStart, pageEnd)
          : const <MilkReportRecord>[];

      final int leftEnd = pageRecords.length < recordsPerTable
          ? pageRecords.length
          : recordsPerTable;
      final List<MilkReportRecord> leftRecords =
          pageRecords.sublist(0, leftEnd);
      final List<MilkReportRecord> rightRecords =
          pageRecords.length > recordsPerTable
              ? pageRecords.sublist(recordsPerTable)
              : const <MilkReportRecord>[];

      final bool isLastPage = pageIdx == pageCount - 1;

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(_pageMargin),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildTitleBanner(reportTitle),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.SizedBox(
                      width: _tableWidth,
                      child: _buildHalfTable(
                        records: leftRecords,
                        startSerialNo: pageStart + 1,
                        targetRowCount: leftRecords.length,
                        morningHeader: morningHeader,
                        eveningHeader: eveningHeader,
                        headerRowHeight: headerRowHeight,
                        includeMorning: includeMorning,
                        includeEvening: includeEvening,
                      ),
                    ),
                    pw.SizedBox(
                      width: _tableWidth,
                      child: _buildHalfTable(
                        records: rightRecords,
                        startSerialNo: pageStart + recordsPerTable + 1,
                        targetRowCount: leftRecords.length,
                        morningHeader: morningHeader,
                        eveningHeader: eveningHeader,
                        headerRowHeight: headerRowHeight,
                        includeMorning: includeMorning,
                        includeEvening: includeEvening,
                        includeTotalRow: isLastPage,
                        totalCows: records.length,
                        totalMorning: totalMorning,
                        totalEvening: totalEvening,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );
    }

    return pdf.save();
  }

  /// Prepares immutable, filtered, and shift-sorted milk report records
  /// without modifying the original [rows].
  ///
  /// Sorting rules:
  /// - Case 1 (Morning ON + Evening ON): Sort by Morning Milk descending.
  /// - Case 2 (Morning ON + Evening OFF): Sort by Morning Milk descending.
  /// - Case 3 (Morning OFF + Evening ON): Sort by Evening Milk descending.
  static List<MilkReportRecord> prepareReportRecords({
    required List<MilkMatrixRow> rows,
    required List<String> dates,
    bool includeMorning = true,
    bool includeEvening = false,
    String searchQuery = '',
  }) {
    final String trimmedSearch = searchQuery.trim();
    final List<String> uniqueDates = dates.toSet().toList();

    final List<MilkReportRecord> computed = <MilkReportRecord>[];

    for (final row in rows) {
      if (trimmedSearch.isNotEmpty && !row.matchesSearch(trimmedSearch)) {
        continue;
      }

      double rawMorning = 0.0;
      double rawEvening = 0.0;

      if (uniqueDates.isNotEmpty) {
        for (final d in uniqueDates) {
          final entry = row.getEntryForDate(d);
          rawMorning += entry.morning;
          rawEvening += entry.evening;
        }
      } else if (row.entries.isNotEmpty) {
        for (final entry in row.entries.values) {
          rawMorning += entry.morning;
          rawEvening += entry.evening;
        }
      }

      final double morning = includeMorning ? _roundMilk(rawMorning) : 0.0;
      final double evening = includeEvening ? _roundMilk(rawEvening) : 0.0;
      final double total = _roundMilk(morning + evening);

      final String tag = row.tagId.trim().isNotEmpty
          ? row.tagId.trim()
          : (row.cattleId.trim().isNotEmpty ? row.cattleId.trim() : '-');

      computed.add(
        MilkReportRecord(
          tagNumber: tag,
          cattleId: row.cattleId.trim(),
          morning: morning,
          evening: evening,
          total: total,
        ),
      );
    }

    computed.sort((a, b) {
      if (includeMorning) {
        final int morningCmp = b.morning.compareTo(a.morning);
        if (morningCmp != 0) return morningCmp;

        if (includeEvening) {
          final int eveningCmp = b.evening.compareTo(a.evening);
          if (eveningCmp != 0) return eveningCmp;
        }
      } else if (includeEvening) {
        final int eveningCmp = b.evening.compareTo(a.evening);
        if (eveningCmp != 0) return eveningCmp;
      }

      final int tagCmp = naturalCompare(a.tagNumber, b.tagNumber);
      if (tagCmp != 0) return tagCmp;

      return naturalCompare(a.cattleId, b.cattleId);
    });

    return computed;
  }

  // ---------------------------------------------------------------------------
  // PDF WIDGET BUILDERS
  // ---------------------------------------------------------------------------

  static pw.Widget _buildTitleBanner(String title) {
    return pw.Container(
      height: 24,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        color: _titleBg,
        border: pw.Border.all(color: _borderColor, width: 0.7),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 15,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.black,
        ),
      ),
    );
  }

  static pw.Widget _buildHalfTable({
    required List<MilkReportRecord> records,
    required int startSerialNo,
    required int targetRowCount,
    required String morningHeader,
    required String eveningHeader,
    required double headerRowHeight,
    required bool includeMorning,
    required bool includeEvening,
    bool includeTotalRow = false,
    int totalCows = 0,
    double totalMorning = 0.0,
    double totalEvening = 0.0,
  }) {
    final bool bothShifts = includeMorning && includeEvening;

    final List<pw.TableRow> tableRows = <pw.TableRow>[
      pw.TableRow(
        decoration: pw.BoxDecoration(color: _headerBg),
        children: [
          _buildHeaderCell('Sr No', headerRowHeight),
          _buildHeaderCell('Tag\nNumber', headerRowHeight),
          if (includeMorning) _buildHeaderCell(morningHeader, headerRowHeight),
          if (includeEvening) _buildHeaderCell(eveningHeader, headerRowHeight),
        ],
      ),
    ];

    for (int i = 0; i < targetRowCount; i++) {
      if (i < records.length) {
        final MilkReportRecord rec = records[i];
        tableRows.add(
          pw.TableRow(
            children: [
              _buildDataCell('${startSerialNo + i}'),
              _buildDataCell(rec.tagNumber),
              if (includeMorning) _buildDataCell(_formatMilkNumber(rec.morning)),
              if (includeEvening) _buildDataCell(_formatMilkNumber(rec.evening)),
            ],
          ),
        );
      } else {
        tableRows.add(
          pw.TableRow(
            children: [
              _buildDataCell(''),
              _buildDataCell(''),
              if (includeMorning) _buildDataCell(''),
              if (includeEvening) _buildDataCell(''),
            ],
          ),
        );
      }
    }

    if (includeTotalRow) {
      tableRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _totalBg),
          children: [
            _buildTotalCell('Total'),
            _buildTotalCell('$totalCows Cows'),
            if (includeMorning) _buildTotalCell(_formatMilkNumber(totalMorning)),
            if (includeEvening) _buildTotalCell(_formatMilkNumber(totalEvening)),
          ],
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _borderColor, width: 0.6),
      columnWidths: bothShifts
          ? const {
              0: pw.FixedColumnWidth(_col4SrWidth),
              1: pw.FixedColumnWidth(_col4TagWidth),
              2: pw.FixedColumnWidth(_col4MorningWidth),
              3: pw.FixedColumnWidth(_col4EveningWidth),
            }
          : const {
              0: pw.FixedColumnWidth(_col3SrWidth),
              1: pw.FixedColumnWidth(_col3TagWidth),
              2: pw.FixedColumnWidth(_col3ShiftWidth),
            },
      children: tableRows,
    );
  }

  static pw.Widget _buildHeaderCell(String text, double height) {
    return pw.Container(
      height: height,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 10.5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.black,
        ),
      ),
    );
  }

  static pw.Widget _buildDataCell(String text) {
    return pw.Container(
      height: _dataRowHeight,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 2),
      child: text.isEmpty
          ? pw.SizedBox.shrink()
          : pw.FittedBox(
              fit: pw.BoxFit.scaleDown,
              child: pw.Text(
                text,
                textAlign: pw.TextAlign.center,
                maxLines: 1,
                style: pw.TextStyle(
                  fontSize: _dataFontSize,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
            ),
    );
  }

  static pw.Widget _buildTotalCell(String text) {
    return pw.Container(
      height: _totalRowHeight,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 2),
      child: pw.FittedBox(
        fit: pw.BoxFit.scaleDown,
        child: pw.Text(
          text,
          textAlign: pw.TextAlign.center,
          maxLines: 1,
          style: pw.TextStyle(
            fontSize: _dataFontSize,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // FORMATTING HELPERS
  // ---------------------------------------------------------------------------

  static String resolveReportTitle({
    String? gaushalaName,
    String? shedNumber,
    String? shedName,
  }) {
    final String cleanShedName = shedName?.trim() ?? '';
    if (cleanShedName.isNotEmpty) {
      return cleanShedName.toLowerCase().startsWith('gaushala ')
          ? cleanShedName
          : 'Gaushala $cleanShedName';
    }
    final String cleanShedNumber = shedNumber?.trim() ?? '';
    if (cleanShedNumber.isNotEmpty) {
      return cleanShedNumber.toLowerCase().startsWith('gaushala ')
          ? cleanShedNumber
          : 'Gaushala $cleanShedNumber';
    }
    final String trimmed = gaushalaName?.trim() ?? '';
    if (trimmed.isEmpty || trimmed == 'Select Gaushala') {
      return 'Milk Production Report';
    }
    return trimmed;
  }

  static String _buildHeaderDateLabel({
    required List<String> dates,
    required String startDate,
    required String endDate,
  }) {
    final String cleanStart = startDate.trim();
    final String cleanEnd = endDate.trim();

    if (cleanStart.isNotEmpty && cleanEnd.isNotEmpty) {
      if (cleanStart == cleanEnd) {
        return _formatShortDate(cleanStart);
      }
      return '${_formatShortDate(cleanStart)} to\n${_formatShortDate(cleanEnd)}';
    }

    if (dates.isNotEmpty) {
      final List<String> sorted = List<String>.from(dates)..sort();
      if (sorted.length == 1) {
        return _formatShortDate(sorted.first);
      }
      return '${_formatShortDate(sorted.first)} to\n${_formatShortDate(sorted.last)}';
    }

    return '';
  }

  static String _formatShortDate(String rawDate) {
    try {
      final DateTime parsed = DateTime.parse(rawDate.trim());
      return DateFormat('dd-MM-yy').format(parsed);
    } catch (_) {
      return rawDate.trim();
    }
  }

  static String _formatMilkNumber(double value) {
    final double rounded = _roundMilk(value);
    if (rounded == rounded.truncateToDouble()) {
      return rounded.toInt().toString();
    }
    return rounded
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  static double _roundMilk(double value) {
    return (value * 1000).roundToDouble() / 1000;
  }
}

class MilkReportRecord {
  final String tagNumber;
  final String cattleId;
  final double morning;
  final double evening;
  final double total;

  const MilkReportRecord({
    required this.tagNumber,
    required this.cattleId,
    required this.morning,
    required this.evening,
    required this.total,
  });
}
