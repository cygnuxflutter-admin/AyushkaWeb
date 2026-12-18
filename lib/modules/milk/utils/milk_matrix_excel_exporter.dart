import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart';

import 'package:ayushka/app/core/utils/file_download_helper.dart';
import '../models/milk_matrix_model.dart';

/// Client-Side Excel (.xlsx) Exporter for Milk Production Report.
///
/// Generates an A4 Portrait printable two-table side-by-side report:
/// - Left Table: records 1..35 (Sr No, Tag Number, Morning, Evening)
/// - Right Table: records 36..70 (Sr No, Tag Number, Morning, Evening)
/// - Repeats the two-table layout on subsequent printed pages when > 70 records
/// - Sorts cows descending by total milk (Morning + Evening)
/// - Displays Morning & Evening totals at the bottom of the report
class MilkMatrixExcelExporter {
  MilkMatrixExcelExporter._();

  static const int recordsPerTable = 35;
  static const int recordsPerPage = recordsPerTable * 2; // 70

  static const String _titleFillColor = '#EDEDED';
  static const String _headerFillColor = '#F2F2F2';
  static const String _dataFillColor = '#FFFFFF';
  static const String _totalFillColor = '#F2F2F2';
  static const String _textColor = '#000000';
  static const String _borderColor = '#333333';

  /// Exports the filtered milk records to an A4-formatted Excel (.xlsx) report
  /// and triggers a browser/client file download.
  static Future<void> exportToExcel({
    required List<MilkMatrixRow> rows,
    required List<String> dates,
    required MilkMatrixSummary summary,
    required String startDate,
    required String endDate,
    String? gaushalaName,
    String? shedNumber,
    String shiftFilter = 'all',
    String searchQuery = '',
  }) async {
    final List<int> bytes = generateExcelBytes(
      rows: rows,
      dates: dates,
      startDate: startDate,
      endDate: endDate,
      gaushalaName: gaushalaName,
      shiftFilter: shiftFilter,
      searchQuery: searchQuery,
    );

    final String safeStart = startDate.replaceAll(':', '-');
    final String safeEnd = endDate.replaceAll(':', '-');
    final String fileName = safeStart == safeEnd
        ? 'Milk_Summary_$safeStart.xlsx'
        : 'Milk_Summary_${safeStart}_to_$safeEnd.xlsx';

    await FileDownloadHelper.download(
      bytes: bytes,
      fileName: fileName,
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }

  /// Generates the formatted `.xlsx` bytes without mutating [rows].
  static List<int> generateExcelBytes({
    required List<MilkMatrixRow> rows,
    required List<String> dates,
    required String startDate,
    required String endDate,
    String? gaushalaName,
    String shiftFilter = 'all',
    String searchQuery = '',
  }) {
    final List<_MilkReportRecord> records = _prepareReportRecords(
      rows: rows,
      dates: dates,
      shiftFilter: shiftFilter,
      searchQuery: searchQuery,
    );

    final Workbook workbook = Workbook();
    final Worksheet sheet = workbook.worksheets[0];
    sheet.name = 'Milk Report';

    final String reportTitle = _resolveReportTitle(gaushalaName);
    final String dateLabel = _buildHeaderDateLabel(
      dates: dates,
      startDate: startDate,
      endDate: endDate,
    );
    final String morningHeader = '$dateLabel\nMorning';
    final String eveningHeader = '$dateLabel\nEvening';

    // -------------------------------------------------------------------------
    // 1. COLUMN WIDTHS (9 columns: Left 1..4, Gap 5, Right 6..9)
    // Total width = 62 + 82 + 100 + 100 + 28 + 62 + 82 + 100 + 100 = 716 px
    // Fits cleanly within A4 Portrait printable width (~726 px at 0.35" margins)
    // -------------------------------------------------------------------------
    _configureColumnWidths(sheet);

    // -------------------------------------------------------------------------
    // 2. PAGED SIDE-BY-SIDE TABLES (70 RECORDS PER PAGE: 35 LEFT + 35 RIGHT)
    // -------------------------------------------------------------------------
    final int pageCount = records.isEmpty
        ? 1
        : (records.length / recordsPerPage).ceil();
    final List<int> pageBreakAfterRows = <int>[];

    int currentRow = 1;

    for (int pageIdx = 0; pageIdx < pageCount; pageIdx++) {
      final int pageStart = pageIdx * recordsPerPage;
      final int pageEnd = (pageStart + recordsPerPage) < records.length
          ? pageStart + recordsPerPage
          : records.length;
      final List<_MilkReportRecord> pageRecords = pageStart < pageEnd
          ? records.sublist(pageStart, pageEnd)
          : const <_MilkReportRecord>[];

      final int leftEnd = pageRecords.length < recordsPerTable
          ? pageRecords.length
          : recordsPerTable;
      final List<_MilkReportRecord> leftRecords = pageRecords.sublist(
        0,
        leftEnd,
      );
      final List<_MilkReportRecord> rightRecords =
          pageRecords.length > recordsPerTable
          ? pageRecords.sublist(recordsPerTable)
          : const <_MilkReportRecord>[];

      // Page Title Banner (A..I merged)
      final int titleRow = currentRow;
      final Range rTitle = sheet.getRangeByIndex(titleRow, 1, titleRow, 9);
      rTitle.merge();
      rTitle.setText(reportTitle);
      _applyTitleStyle(rTitle);
      sheet.setRowHeightInPixels(titleRow, 30);
      currentRow++;

      // Left & Right Table Column Headers
      final int headerRow = currentRow;
      _writeTableHeader(
        sheet: sheet,
        row: headerRow,
        startCol: 1,
        morningHeader: morningHeader,
        eveningHeader: eveningHeader,
      );
      _writeTableHeader(
        sheet: sheet,
        row: headerRow,
        startCol: 6,
        morningHeader: morningHeader,
        eveningHeader: eveningHeader,
      );
      final double headerHeight = dateLabel.contains('\n') ? 60.0 : 50.0;
      sheet.setRowHeightInPixels(headerRow, headerHeight);
      currentRow++;

      // Aligned Data Rows (both tables share identical row count per page block)
      final int blockRowCount = leftRecords.length;
      for (int i = 0; i < blockRowCount; i++) {
        final int dataRow = currentRow;

        final _MilkReportRecord leftItem = leftRecords[i];
        _writeDataRow(
          sheet: sheet,
          row: dataRow,
          startCol: 1,
          serialNo: pageStart + i + 1,
          record: leftItem,
        );

        if (i < rightRecords.length) {
          final _MilkReportRecord rightItem = rightRecords[i];
          _writeDataRow(
            sheet: sheet,
            row: dataRow,
            startCol: 6,
            serialNo: pageStart + recordsPerTable + i + 1,
            record: rightItem,
          );
        } else {
          _writeEmptyDataRow(sheet: sheet, row: dataRow, startCol: 6);
        }

        sheet.setRowHeightInPixels(dataRow, 23);
        currentRow++;
      }

      // Add manual page break after every completed 70-record page if more remain
      if (pageIdx < pageCount - 1) {
        pageBreakAfterRows.add(currentRow - 1);
      }
    }

    // -------------------------------------------------------------------------
    // 3. MORNING & EVENING TOTALS AT THE BOTTOM OF THE REPORT
    // -------------------------------------------------------------------------
    double totalMorning = 0.0;
    double totalEvening = 0.0;
    for (final rec in records) {
      totalMorning += rec.morning;
      totalEvening += rec.evening;
    }
    totalMorning = _roundMilk(totalMorning);
    totalEvening = _roundMilk(totalEvening);

    // Subtle 1-row spacing before Totals row (matching reference layout)
    sheet.setRowHeightInPixels(currentRow, 12);
    currentRow++;

    final int totalRow = currentRow;
    final Range rTotalLabel = sheet.getRangeByIndex(totalRow, 6);
    rTotalLabel.setText('Total');
    _applyTotalCellStyle(rTotalLabel);

    final Range rTotalTagBlank = sheet.getRangeByIndex(totalRow, 7);
    rTotalTagBlank.setText('');
    _applyTotalCellStyle(rTotalTagBlank);

    final Range rTotalMorning = sheet.getRangeByIndex(totalRow, 8);
    rTotalMorning.setNumber(totalMorning);
    _applyTotalCellStyle(rTotalMorning);

    final Range rTotalEvening = sheet.getRangeByIndex(totalRow, 9);
    rTotalEvening.setNumber(totalEvening);
    _applyTotalCellStyle(rTotalEvening);

    sheet.setRowHeightInPixels(totalRow, 26);

    // -------------------------------------------------------------------------
    // 4. A4 PORTRAIT PRINT CONFIGURATION
    // -------------------------------------------------------------------------
    _configurePageSetup(sheet);

    final List<int> rawBytes = workbook.saveAsStream();
    workbook.dispose();

    return _applyOoxmlPrintSettings(
      rawBytes,
      pageBreakAfterRows: pageBreakAfterRows,
    );
  }

  /// Prepares immutable, filtered, and descending-sorted milk report records
  /// without modifying the original [rows].
  static List<_MilkReportRecord> _prepareReportRecords({
    required List<MilkMatrixRow> rows,
    required List<String> dates,
    String shiftFilter = 'all',
    String searchQuery = '',
  }) {
    final String normalizedShift = shiftFilter.trim().toLowerCase();
    final String trimmedSearch = searchQuery.trim();
    final List<String> uniqueDates = dates.toSet().toList();

    final List<_MilkReportRecord> computed = <_MilkReportRecord>[];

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

      double morning = rawMorning;
      double evening = rawEvening;

      if (normalizedShift == 'morning') {
        evening = 0.0;
      } else if (normalizedShift == 'evening') {
        morning = 0.0;
      }

      morning = _roundMilk(morning);
      evening = _roundMilk(evening);
      final double total = _roundMilk(morning + evening);

      final String tag = row.tagId.trim().isNotEmpty
          ? row.tagId.trim()
          : (row.cattleId.trim().isNotEmpty ? row.cattleId.trim() : '-');

      computed.add(
        _MilkReportRecord(
          tagNumber: tag,
          cattleId: row.cattleId.trim(),
          morning: morning,
          evening: evening,
          total: total,
        ),
      );
    }

    computed.sort((a, b) {
      final int totalCmp = b.total.compareTo(a.total);
      if (totalCmp != 0) return totalCmp;

      final int morningCmp = b.morning.compareTo(a.morning);
      if (morningCmp != 0) return morningCmp;

      final int tagCmp = naturalCompare(a.tagNumber, b.tagNumber);
      if (tagCmp != 0) return tagCmp;

      return naturalCompare(a.cattleId, b.cattleId);
    });

    return computed;
  }

  // ---------------------------------------------------------------------------
  // SHEET LAYOUT & CELL WRITERS
  // ---------------------------------------------------------------------------

  static void _configureColumnWidths(Worksheet sheet) {
    // Left Table (Cols 1..4)
    sheet.setColumnWidthInPixels(1, 62); // Sr No
    sheet.setColumnWidthInPixels(2, 82); // Tag Number
    sheet.setColumnWidthInPixels(3, 100); // Morning
    sheet.setColumnWidthInPixels(4, 100); // Evening

    // Spacer Column (Col 5)
    sheet.setColumnWidthInPixels(5, 28);

    // Right Table (Cols 6..9)
    sheet.setColumnWidthInPixels(6, 62); // Sr No
    sheet.setColumnWidthInPixels(7, 82); // Tag Number
    sheet.setColumnWidthInPixels(8, 100); // Morning
    sheet.setColumnWidthInPixels(9, 100); // Evening
  }

  static void _writeTableHeader({
    required Worksheet sheet,
    required int row,
    required int startCol,
    required String morningHeader,
    required String eveningHeader,
  }) {
    final Range rSr = sheet.getRangeByIndex(row, startCol);
    rSr.setText('Sr No');
    _applyHeaderStyle(rSr);

    final Range rTag = sheet.getRangeByIndex(row, startCol + 1);
    rTag.setText('Tag\nNumber');
    _applyHeaderStyle(rTag);

    final Range rMorning = sheet.getRangeByIndex(row, startCol + 2);
    rMorning.setText(morningHeader);
    _applyHeaderStyle(rMorning);

    final Range rEvening = sheet.getRangeByIndex(row, startCol + 3);
    rEvening.setText(eveningHeader);
    _applyHeaderStyle(rEvening);
  }

  static void _writeDataRow({
    required Worksheet sheet,
    required int row,
    required int startCol,
    required int serialNo,
    required _MilkReportRecord record,
  }) {
    final Range rSr = sheet.getRangeByIndex(row, startCol);
    rSr.setNumber(serialNo.toDouble());
    _applyDataCellStyle(rSr);

    final Range rTag = sheet.getRangeByIndex(row, startCol + 1);
    rTag.setText(record.tagNumber);
    _applyDataCellStyle(rTag);

    final Range rMorning = sheet.getRangeByIndex(row, startCol + 2);
    rMorning.setNumber(record.morning);
    _applyDataCellStyle(rMorning);

    final Range rEvening = sheet.getRangeByIndex(row, startCol + 3);
    rEvening.setNumber(record.evening);
    _applyDataCellStyle(rEvening);
  }

  static void _writeEmptyDataRow({
    required Worksheet sheet,
    required int row,
    required int startCol,
  }) {
    for (int offset = 0; offset < 4; offset++) {
      final Range cell = sheet.getRangeByIndex(row, startCol + offset);
      cell.setText('');
      _applyDataCellStyle(cell);
    }
  }

  // ---------------------------------------------------------------------------
  // CELL STYLING HELPERS
  // ---------------------------------------------------------------------------

  static void _applyTitleStyle(Range range) {
    range.cellStyle.bold = true;
    range.cellStyle.fontSize = 14;
    range.cellStyle.fontColor = _textColor;
    range.cellStyle.backColor = _titleFillColor;
    range.cellStyle.hAlign = HAlignType.center;
    range.cellStyle.vAlign = VAlignType.center;
    _setCellBorders(range);
  }

  static void _applyHeaderStyle(Range range) {
    range.cellStyle.bold = true;
    range.cellStyle.fontSize = 11;
    range.cellStyle.fontColor = _textColor;
    range.cellStyle.backColor = _headerFillColor;
    range.cellStyle.hAlign = HAlignType.center;
    range.cellStyle.vAlign = VAlignType.center;
    range.cellStyle.wrapText = true;
    _setCellBorders(range);
  }

  static void _applyDataCellStyle(Range range) {
    range.cellStyle.bold = false;
    range.cellStyle.fontSize = 11;
    range.cellStyle.fontColor = _textColor;
    range.cellStyle.backColor = _dataFillColor;
    range.cellStyle.hAlign = HAlignType.center;
    range.cellStyle.vAlign = VAlignType.center;
    _setCellBorders(range);
  }

  static void _applyTotalCellStyle(Range range) {
    range.cellStyle.bold = true;
    range.cellStyle.fontSize = 11;
    range.cellStyle.fontColor = _textColor;
    range.cellStyle.backColor = _totalFillColor;
    range.cellStyle.hAlign = HAlignType.center;
    range.cellStyle.vAlign = VAlignType.center;
    _setCellBorders(range);
  }

  static void _setCellBorders(Range range) {
    range.cellStyle.borders.all.lineStyle = LineStyle.thin;
    range.cellStyle.borders.all.color = _borderColor;
  }

  // ---------------------------------------------------------------------------
  // A4 PORTRAIT PRINT & OOXML SETTINGS
  // ---------------------------------------------------------------------------

  static void _configurePageSetup(Worksheet sheet) {
    sheet.pageSetup.paperSize = ExcelPaperSize.paperA4;
    sheet.pageSetup.orientation = ExcelPageOrientation.portrait;
    sheet.pageSetup.isFitToPage = true;
    sheet.pageSetup.fitToPagesWide = 1;
    sheet.pageSetup.fitToPagesTall = 1;
    sheet.pageSetup.isCenterHorizontally = true;
    sheet.pageSetup.showGridlines = false;
    sheet.pageSetup.leftMargin = 0.35;
    sheet.pageSetup.rightMargin = 0.35;
    sheet.pageSetup.topMargin = 0.35;
    sheet.pageSetup.bottomMargin = 0.35;
    sheet.pageSetup.headerMargin = 0.2;
    sheet.pageSetup.footerMargin = 0.2;
  }

  /// Syncfusion omits `<pageSetup>` when A4 + Portrait + fitToWidth=1 match its
  /// internal defaults, forces `fitToPagesTall=0` to `1`, and lacks a public
  /// `rowBreaks` API. Post-processing `sheet1.xml` ensures Excel/LibreOffice
  /// honor A4 Portrait, Fit-to-1-Page-Wide (auto-height), and explicit 70-row
  /// page breaks.
  static List<int> _applyOoxmlPrintSettings(
    List<int> rawBytes, {
    required List<int> pageBreakAfterRows,
  }) {
    final Archive decoded = ZipDecoder().decodeBytes(rawBytes);
    final Archive updated = Archive();

    for (final ArchiveFile file in decoded.files) {
      if (file.name == 'xl/worksheets/sheet1.xml') {
        String xml = utf8.decode(file.content as List<int>);

        const String pageSetupTag =
            '<pageSetup paperSize="9" orientation="portrait" fitToWidth="1" fitToHeight="0"/>';
        final RegExp existingPageSetup = RegExp(r'<pageSetup\b[^>]*/>');
        if (existingPageSetup.hasMatch(xml)) {
          xml = xml.replaceFirst(existingPageSetup, pageSetupTag);
        } else {
          xml = xml.replaceFirst(
            '<headerFooter',
            '$pageSetupTag<headerFooter',
          );
        }

        if (pageBreakAfterRows.isNotEmpty) {
          final StringBuffer breaksXml = StringBuffer()
            ..write('<rowBreaks count="${pageBreakAfterRows.length}" ')
            ..write('manualBreakCount="${pageBreakAfterRows.length}">');
          for (final int rowIdx in pageBreakAfterRows) {
            breaksXml.write('<brk id="$rowIdx" max="16383" man="1"/>');
          }
          breaksXml.write('</rowBreaks>');

          final RegExp headerFooterRegex = RegExp(
            r'<headerFooter\b[^>]*(?:/>|>.*?</headerFooter>)',
            dotAll: true,
          );
          xml = xml.replaceFirstMapped(
            headerFooterRegex,
            (match) => '${match.group(0)}$breaksXml',
          );
        }

        final List<int> encodedXml = utf8.encode(xml);
        updated.addFile(ArchiveFile(file.name, encodedXml.length, encodedXml));
      } else {
        updated.addFile(file);
      }
    }

    return ZipEncoder().encode(updated);
  }

  // ---------------------------------------------------------------------------
  // FORMATTING HELPERS
  // ---------------------------------------------------------------------------

  static String _resolveReportTitle(String? gaushalaName) {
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

  static double _roundMilk(double value) {
    return (value * 1000).roundToDouble() / 1000;
  }
}

class _MilkReportRecord {
  final String tagNumber;
  final String cattleId;
  final double morning;
  final double evening;
  final double total;

  const _MilkReportRecord({
    required this.tagNumber,
    required this.cattleId,
    required this.morning,
    required this.evening,
    required this.total,
  });
}
