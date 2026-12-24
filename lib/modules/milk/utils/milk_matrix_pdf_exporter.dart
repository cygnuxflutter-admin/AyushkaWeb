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
/// - When the selected columns do not fit a half-page table, falls back to a
///   single full-width table (A4 Portrait, or A4 Landscape when even that is
///   too narrow) with the same fonts, colours and Total row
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

  // Generic layout (any other column combination). Identity columns keep the
  // 4-column widths above; milk columns share the remaining width.
  static const double _cowColWidth = 68.0;
  static const double _minDataColWidth = 52.0;

  // Single-table fallback: rows per page (title + header + total row included).
  static const double _portraitPrintableWidth = 571.28;
  static const int _singlePortraitRowsPerPage = 35;
  static const int _singleLandscapeRowsPerPage = 22;

  static const double _dataFontSize = 15.5;
  static const double _dataRowHeight = 20.5;
  static const double _totalRowHeight = 22.0;

  static final PdfColor _titleBg = PdfColor.fromHex('#EDEDED');
  static final PdfColor _headerBg = PdfColor.fromHex('#F2F2F2');
  static final PdfColor _totalBg = PdfColor.fromHex('#F2F2F2');
  static final PdfColor _borderColor = PdfColor.fromHex('#333333');

  // Comparison colours (same as the on-screen ledger): above / below reference.
  static final PdfColor _upBg = PdfColor.fromHex('#E8F6E6');
  static final PdfColor _upText = PdfColor.fromHex('#165F12');
  static final PdfColor _downBg = PdfColor.fromHex('#FCEBE9');
  static final PdfColor _downText = PdfColor.fromHex('#C5221F');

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

  /// Whether [dataColumnCount] milk columns fit the two-table side-by-side layout.
  static bool fitsSideBySide({
    required int dataColumnCount,
    required bool includeCow,
    required bool includeTag,
  }) =>
      dataColumnCount <=
      maxDataColumns(includeCow: includeCow, includeTag: includeTag);

  /// Most milk columns that fit in one half-table without shrinking the font.
  static int maxDataColumns({
    required bool includeCow,
    required bool includeTag,
  }) {
    final double used =
        _col4SrWidth +
        (includeCow ? _cowColWidth : 0.0) +
        (includeTag ? _col4TagWidth : 0.0);
    final int fit = ((_tableWidth - used) / _minDataColWidth).floor();
    return fit < 1 ? 1 : fit;
  }

  /// Exports the selected ledger [columns] in the same two-table A4 layout
  /// and triggers a client file download.
  static Future<void> exportColumnsToPdf({
    required List<MilkMatrixRow> rows,
    required List<MilkPdfColumn> columns,
    required String startDate,
    required String endDate,
    bool includeCow = false,
    bool includeTag = true,
    int sortColumnIndex = 0,
    String? gaushalaName,
    String? shedNumber,
    String? shedName,
    String searchQuery = '',
  }) async {
    final Uint8List bytes = await generateColumnsPdfBytes(
      rows: rows,
      columns: columns,
      includeCow: includeCow,
      includeTag: includeTag,
      sortColumnIndex: sortColumnIndex,
      startDate: startDate,
      endDate: endDate,
      gaushalaName: gaushalaName,
      shedNumber: shedNumber,
      shedName: shedName,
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
  /// Shift-based variant: range totals of Morning and/or Evening.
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

    final String dateLabel = _buildHeaderDateLabel(
      dates: dates,
      startDate: startDate,
      endDate: endDate,
    );

    return generateColumnsPdfBytes(
      rows: rows,
      columns: _rangeShiftColumns(
        dates: dates,
        dateLabel: dateLabel,
        includeMorning: includeMorning,
        includeEvening: includeEvening,
      ),
      includeTag: true,
      startDate: startDate,
      endDate: endDate,
      gaushalaName: gaushalaName,
      shedNumber: shedNumber,
      shedName: shedName,
      searchQuery: searchQuery,
    );
  }

  /// Generates A4 Portrait PDF bytes for any set of milk [columns].
  static Future<Uint8List> generateColumnsPdfBytes({
    required List<MilkMatrixRow> rows,
    required List<MilkPdfColumn> columns,
    bool includeCow = false,
    bool includeTag = true,
    int sortColumnIndex = 0,
    String startDate = '',
    String endDate = '',
    String? gaushalaName,
    String? shedNumber,
    String? shedName,
    String searchQuery = '',
  }) async {
    if (columns.isEmpty) {
      throw ArgumentError(
        'Please select at least one column to download the report.',
      );
    }

    final List<_PdfRecord> records = _prepareRecords(
      rows: rows,
      columns: columns,
      sortColumnIndex: sortColumnIndex,
      searchQuery: searchQuery,
    );

    final String reportTitle = resolveReportTitle(
      gaushalaName: gaushalaName,
      shedNumber: shedNumber,
      shedName: shedName,
    );
    final String rangeLabel = buildTitleDateRange(
      startDate: startDate,
      endDate: endDate,
    );
    // Banner shows the selected dates, e.g. "Gaushala 1  (21-12-26 to 23-12-26)".
    final String bannerTitle = rangeLabel.isEmpty
        ? reportTitle
        : '$reportTitle  ($rangeLabel)';
    final List<String> headers = columns.map((c) => c.header).toList();
    final bool hasThreeLineHeader = headers.any(
      (h) => '\n'.allMatches(h).length >= 2,
    );
    final double headerRowHeight = hasThreeLineHeader ? 42.0 : 36.0;

    final List<double> totals = List<double>.filled(columns.length, 0.0);
    for (final rec in records) {
      for (int c = 0; c < columns.length; c++) {
        totals[c] += rec.values[c];
      }
    }
    for (int c = 0; c < totals.length; c++) {
      totals[c] = _roundMilk(totals[c]);
    }
    final List<int> totalTrends = [
      for (int c = 0; c < columns.length; c++)
        columns[c].compareOf == null || columns[c].totalCompareValue == null
            ? 0
            : _trend(totals[c], columns[c].totalCompareValue!),
    ];

    final pw.Document pdf = pw.Document(
      title: reportTitle,
      author: 'Ayushka Dairy & Livestock Management',
    );

    if (!fitsSideBySide(
      dataColumnCount: columns.length,
      includeCow: includeCow,
      includeTag: includeTag,
    )) {
      _addSingleTablePages(
        pdf: pdf,
        reportTitle: bannerTitle,
        records: records,
        includeCow: includeCow,
        includeTag: includeTag,
        headers: headers,
        headerRowHeight: headerRowHeight,
        totals: totals,
        totalTrends: totalTrends,
      );
      return pdf.save();
    }

    final _HalfTableLayout layout = _HalfTableLayout(
      includeCow: includeCow,
      includeTag: includeTag,
      headers: headers,
      headerRowHeight: headerRowHeight,
    );

    final int pageCount = records.isEmpty
        ? 1
        : (records.length / recordsPerPage).ceil();

    for (int pageIdx = 0; pageIdx < pageCount; pageIdx++) {
      final int pageStart = pageIdx * recordsPerPage;
      final int pageEnd = (pageStart + recordsPerPage) < records.length
          ? pageStart + recordsPerPage
          : records.length;
      final List<_PdfRecord> pageRecords = pageStart < pageEnd
          ? records.sublist(pageStart, pageEnd)
          : const <_PdfRecord>[];

      final int leftEnd = pageRecords.length < recordsPerTable
          ? pageRecords.length
          : recordsPerTable;
      final List<_PdfRecord> leftRecords = pageRecords.sublist(0, leftEnd);
      final List<_PdfRecord> rightRecords = pageRecords.length > recordsPerTable
          ? pageRecords.sublist(recordsPerTable)
          : const <_PdfRecord>[];

      final bool isLastPage = pageIdx == pageCount - 1;

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(_pageMargin),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildTitleBanner(bannerTitle),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.SizedBox(
                      width: _tableWidth,
                      child: _buildHalfTable(
                        layout: layout,
                        records: leftRecords,
                        startSerialNo: pageStart + 1,
                        targetRowCount: leftRecords.length,
                      ),
                    ),
                    pw.SizedBox(
                      width: _tableWidth,
                      child: _buildHalfTable(
                        layout: layout,
                        records: rightRecords,
                        startSerialNo: pageStart + recordsPerTable + 1,
                        targetRowCount: leftRecords.length,
                        includeTotalRow: isLastPage,
                        totalCows: records.length,
                        totals: totals,
                        totalTrends: totalTrends,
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

  /// Single full-width table, used when the columns don't fit side by side.
  /// Portrait when the columns fit its width at a readable size, else Landscape.
  static void _addSingleTablePages({
    required pw.Document pdf,
    required String reportTitle,
    required List<_PdfRecord> records,
    required bool includeCow,
    required bool includeTag,
    required List<String> headers,
    required double headerRowHeight,
    required List<double> totals,
    required List<int> totalTrends,
  }) {
    final double neededWidth =
        _col4SrWidth +
        (includeCow ? _cowColWidth : 0.0) +
        (includeTag ? _col4TagWidth : 0.0) +
        headers.length * _minDataColWidth;
    final bool portrait = neededWidth <= _portraitPrintableWidth;
    final PdfPageFormat format = portrait
        ? PdfPageFormat.a4
        : PdfPageFormat.a4.landscape;
    final double tableWidth = format.width - 2 * _pageMargin;
    final int rowsPerPage = portrait
        ? _singlePortraitRowsPerPage
        : _singleLandscapeRowsPerPage;

    final _HalfTableLayout layout = _HalfTableLayout(
      includeCow: includeCow,
      includeTag: includeTag,
      headers: headers,
      headerRowHeight: headerRowHeight,
      tableWidth: tableWidth,
    );

    final int pageCount = records.isEmpty
        ? 1
        : (records.length / rowsPerPage).ceil();

    for (int pageIdx = 0; pageIdx < pageCount; pageIdx++) {
      final int pageStart = pageIdx * rowsPerPage;
      final int pageEnd = (pageStart + rowsPerPage) < records.length
          ? pageStart + rowsPerPage
          : records.length;
      final List<_PdfRecord> pageRecords = pageStart < pageEnd
          ? records.sublist(pageStart, pageEnd)
          : const <_PdfRecord>[];
      final bool isLastPage = pageIdx == pageCount - 1;

      pdf.addPage(
        pw.Page(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(_pageMargin),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildTitleBanner(reportTitle),
                pw.SizedBox(height: 4),
                _buildHalfTable(
                  layout: layout,
                  records: pageRecords,
                  startSerialNo: pageStart + 1,
                  targetRowCount: pageRecords.length,
                  includeTotalRow: isLastPage,
                  totalCows: records.length,
                  totals: totals,
                  totalTrends: totalTrends,
                ),
              ],
            );
          },
        ),
      );
    }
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
    final List<MilkPdfColumn> columns = _rangeShiftColumns(
      dates: dates,
      dateLabel: '',
      includeMorning: includeMorning,
      includeEvening: includeEvening,
    );
    if (columns.isEmpty) return const <MilkReportRecord>[];

    final records = _prepareRecords(
      rows: rows,
      columns: columns,
      searchQuery: searchQuery,
    );

    return records.map((rec) {
      final double morning = includeMorning ? rec.values[0] : 0.0;
      final double evening = includeEvening
          ? rec.values[includeMorning ? 1 : 0]
          : 0.0;
      return MilkReportRecord(
        tagNumber: rec.tagNumber,
        cattleId: rec.cattleId,
        morning: morning,
        evening: evening,
        total: _roundMilk(morning + evening),
      );
    }).toList();
  }

  /// Morning / Evening totals over the whole date range (the original report columns).
  static List<MilkPdfColumn> _rangeShiftColumns({
    required List<String> dates,
    required String dateLabel,
    required bool includeMorning,
    required bool includeEvening,
  }) {
    final List<String> uniqueDates = dates.toSet().toList();

    double sumOf(
      MilkMatrixRow row,
      double Function(MilkMatrixShiftEntry e) pick,
    ) {
      double sum = 0.0;
      if (uniqueDates.isNotEmpty) {
        for (final d in uniqueDates) {
          sum += pick(row.getEntryForDate(d));
        }
      } else {
        for (final entry in row.entries.values) {
          sum += pick(entry);
        }
      }
      return sum;
    }

    return [
      if (includeMorning)
        MilkPdfColumn(
          header: '$dateLabel\nMorning',
          valueOf: (row) => sumOf(row, (e) => e.morning),
        ),
      if (includeEvening)
        MilkPdfColumn(
          header: '$dateLabel\nEvening',
          valueOf: (row) => sumOf(row, (e) => e.evening),
        ),
    ];
  }

  /// Filters by [searchQuery] and sorts descending by the [sortColumnIndex]
  /// column, then by the remaining columns in order, then by tag number.
  static List<_PdfRecord> _prepareRecords({
    required List<MilkMatrixRow> rows,
    required List<MilkPdfColumn> columns,
    int sortColumnIndex = 0,
    String searchQuery = '',
  }) {
    final String trimmedSearch = searchQuery.trim();
    final List<_PdfRecord> computed = <_PdfRecord>[];

    for (final row in rows) {
      if (trimmedSearch.isNotEmpty && !row.matchesSearch(trimmedSearch)) {
        continue;
      }

      final String tag = row.tagId.trim().isNotEmpty
          ? row.tagId.trim()
          : (row.cattleId.trim().isNotEmpty ? row.cattleId.trim() : '-');
      final String id = row.cattleId.trim();
      final String name = row.calfName.trim();
      final String cow = id.isEmpty
          ? (name.isEmpty ? '-' : name)
          : (name.isEmpty || name == id ? id : '$id $name');

      computed.add(
        _PdfRecord(
          tagNumber: tag,
          cattleId: id,
          cowLabel: cow,
          values: [for (final c in columns) _roundMilk(c.valueOf(row))],
          trends: [
            for (final c in columns)
              c.compareOf == null
                  ? 0
                  : _trend(c.valueOf(row), c.compareOf!(row)),
          ],
        ),
      );
    }

    final int primary =
        (sortColumnIndex >= 0 && sortColumnIndex < columns.length)
        ? sortColumnIndex
        : 0;
    final List<int> order = [
      primary,
      for (int i = 0; i < columns.length; i++)
        if (i != primary) i,
    ];

    computed.sort((a, b) {
      for (final i in order) {
        final int cmp = b.values[i].compareTo(a.values[i]);
        if (cmp != 0) return cmp;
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
      padding: const pw.EdgeInsets.symmetric(horizontal: 6),
      child: pw.FittedBox(
        fit: pw.BoxFit.scaleDown,
        child: pw.Text(
          title,
          maxLines: 1,
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
      ),
    );
  }

  /// "21-12-26 to 23-12-26", or "24-12-26" for a single day; '' when unknown.
  static String buildTitleDateRange({
    required String startDate,
    required String endDate,
  }) {
    final String start = startDate.trim();
    final String end = endDate.trim();
    if (start.isEmpty && end.isEmpty) return '';
    if (start.isEmpty || end.isEmpty || start == end) {
      return _formatShortDate(start.isEmpty ? end : start);
    }
    return '${_formatShortDate(start)} to ${_formatShortDate(end)}';
  }

  static pw.Widget _buildHalfTable({
    required _HalfTableLayout layout,
    required List<_PdfRecord> records,
    required int startSerialNo,
    required int targetRowCount,
    bool includeTotalRow = false,
    int totalCows = 0,
    List<double> totals = const <double>[],
    List<int> totalTrends = const <int>[],
  }) {
    final double headerRowHeight = layout.headerRowHeight;

    final List<pw.TableRow> tableRows = <pw.TableRow>[
      pw.TableRow(
        decoration: pw.BoxDecoration(color: _headerBg),
        children: [
          _buildHeaderCell('Sr No', headerRowHeight),
          if (layout.includeCow) _buildHeaderCell('Cow', headerRowHeight),
          if (layout.includeTag)
            _buildHeaderCell('Tag\nNumber', headerRowHeight),
          for (final h in layout.headers) _buildHeaderCell(h, headerRowHeight),
        ],
      ),
    ];

    for (int i = 0; i < targetRowCount; i++) {
      if (i < records.length) {
        final _PdfRecord rec = records[i];
        tableRows.add(
          pw.TableRow(
            children: [
              _buildDataCell('${startSerialNo + i}'),
              if (layout.includeCow) _buildDataCell(rec.cowLabel),
              if (layout.includeTag) _buildDataCell(rec.tagNumber),
              for (int c = 0; c < rec.values.length; c++)
                _buildDataCell(
                  _formatMilkNumber(rec.values[c]),
                  trend: rec.trends[c],
                ),
            ],
          ),
        );
      } else {
        tableRows.add(
          pw.TableRow(
            children: [
              for (int c = 0; c < layout.columnCount; c++) _buildDataCell(''),
            ],
          ),
        );
      }
    }

    if (includeTotalRow) {
      final int identityCount =
          (layout.includeCow ? 1 : 0) + (layout.includeTag ? 1 : 0);
      tableRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _totalBg),
          children: [
            _buildTotalCell('Total'),
            for (int c = 0; c < identityCount; c++)
              _buildTotalCell(c == identityCount - 1 ? '$totalCows Cows' : ''),
            for (int c = 0; c < totals.length; c++)
              _buildTotalCell(
                _formatMilkNumber(totals[c]),
                trend: c < totalTrends.length ? totalTrends[c] : 0,
              ),
          ],
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _borderColor, width: 0.6),
      columnWidths: layout.columnWidths,
      children: tableRows,
    );
  }

  static pw.Widget _buildHeaderCell(String text, double height) {
    return pw.Container(
      height: height,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: pw.FittedBox(
        fit: pw.BoxFit.scaleDown,
        child: pw.Text(
          text,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 10.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
      ),
    );
  }

  /// 1 = above reference (green), -1 = below (red), 0 = no colour.
  /// Compared at one decimal so it matches the colours on screen.
  static int _trend(double value, double reference) {
    return (value * 10).round().compareTo((reference * 10).round());
  }

  static PdfColor? _trendBg(int trend) =>
      trend > 0 ? _upBg : (trend < 0 ? _downBg : null);

  static PdfColor _trendText(int trend) =>
      trend > 0 ? _upText : (trend < 0 ? _downText : PdfColors.black);

  static pw.Widget _buildDataCell(String text, {int trend = 0}) {
    return pw.Container(
      height: _dataRowHeight,
      color: _trendBg(trend),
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
                  color: _trendText(trend),
                ),
              ),
            ),
    );
  }

  static pw.Widget _buildTotalCell(String text, {int trend = 0}) {
    return pw.Container(
      height: _totalRowHeight,
      color: _trendBg(trend),
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 2),
      // An empty FittedBox has zero size and fails layout, so leave blank cells empty.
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
                  color: _trendText(trend),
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

/// A milk value column of the PDF report.
class MilkPdfColumn {
  /// Header text; use '\n' for line breaks (e.g. "24-12-26\nMorning").
  final String header;
  final double Function(MilkMatrixRow row) valueOf;

  /// When set, each value is coloured against this one: green above, red below
  /// (compared at one decimal, like the on-screen ledger).
  final double Function(MilkMatrixRow row)? compareOf;

  /// Reference for the Total row when [compareOf] is set.
  final double? totalCompareValue;

  const MilkPdfColumn({
    required this.header,
    required this.valueOf,
    this.compareOf,
    this.totalCompareValue,
  });
}

class _PdfRecord {
  final String tagNumber;
  final String cattleId;
  final String cowLabel;
  final List<double> values;

  /// Per column: 1 above its comparison value, -1 below, 0 not compared.
  final List<int> trends;

  const _PdfRecord({
    required this.tagNumber,
    required this.cattleId,
    required this.cowLabel,
    required this.values,
    required this.trends,
  });
}

/// Column set and widths of one half-table (both halves share it).
class _HalfTableLayout {
  final bool includeCow;
  final bool includeTag;
  final List<String> headers;
  final double headerRowHeight;
  final double tableWidth;

  const _HalfTableLayout({
    required this.includeCow,
    required this.includeTag,
    required this.headers,
    required this.headerRowHeight,
    this.tableWidth = MilkMatrixPdfExporter._tableWidth,
  });

  int get columnCount =>
      1 + (includeCow ? 1 : 0) + (includeTag ? 1 : 0) + headers.length;

  Map<int, pw.TableColumnWidth> get columnWidths {
    final bool isHalfTable = tableWidth == MilkMatrixPdfExporter._tableWidth;

    // Original layouts (Sr No + Tag + one or two milk columns) are kept exactly.
    if (isHalfTable && !includeCow && includeTag && headers.length == 1) {
      return const {
        0: pw.FixedColumnWidth(MilkMatrixPdfExporter._col3SrWidth),
        1: pw.FixedColumnWidth(MilkMatrixPdfExporter._col3TagWidth),
        2: pw.FixedColumnWidth(MilkMatrixPdfExporter._col3ShiftWidth),
      };
    }
    if (isHalfTable && !includeCow && includeTag && headers.length == 2) {
      return const {
        0: pw.FixedColumnWidth(MilkMatrixPdfExporter._col4SrWidth),
        1: pw.FixedColumnWidth(MilkMatrixPdfExporter._col4TagWidth),
        2: pw.FixedColumnWidth(MilkMatrixPdfExporter._col4MorningWidth),
        3: pw.FixedColumnWidth(MilkMatrixPdfExporter._col4EveningWidth),
      };
    }

    final widths = <double>[
      MilkMatrixPdfExporter._col4SrWidth,
      if (includeCow) MilkMatrixPdfExporter._cowColWidth,
      if (includeTag) MilkMatrixPdfExporter._col4TagWidth,
    ];
    final double used = widths.fold(0.0, (a, b) => a + b);
    final double each = headers.isEmpty
        ? 0.0
        : (tableWidth - used) / headers.length;
    widths.addAll(List<double>.filled(headers.length, each));

    return {
      for (int i = 0; i < widths.length; i++) i: pw.FixedColumnWidth(widths[i]),
    };
  }
}
