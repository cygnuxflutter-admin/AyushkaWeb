import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/file_download_helper.dart';
import 'reproduction_report_table.dart';

/// Client-side PDF exporter for every Reproduction Report tab.
///
/// Same layout as the Pregnant / Cattle Type PDF: A4 portrait, a title box and
/// two side-by-side tables of 35 records (70 per page). Each shed starts on a
/// new page. Prints the columns and sort order chosen on screen.
class CowReproductionReportPdfExporter {
  CowReproductionReportPdfExporter._();

  static const int recordsPerTable = 35;
  static const int recordsPerPage = recordsPerTable * 2; // 70

  /// More columns than this are not readable in a half-page table.
  static const int maxColumns = 6;

  // A4 Portrait: 595.28 x 841.89 pt. With 12 pt margins:
  // Printable width = 571.28 pt = 276 pt (Left) + 19.28 pt (Gap) + 276 pt (Right)
  // Used height = title box (~42 pt with a date range) + 4 pt + 28 pt header
  // + 35 * 20.5 pt rows = ~792 pt of the 817.89 pt available.
  static const double _pageMargin = 12.0;
  static const double _tableWidth = 276.0;
  static const double _colSrWidth = 46.0;
  static const double _headerRowHeight = 28.0;
  static const double _dataRowHeight = 20.5;
  static const double _dataFontSize = 12.0;
  static const double _minFontSize = 6.5;
  static const double _cellPadding = 3.0;

  static final PdfColor _headerBg = PdfColor.fromHex('#EDEDED');
  static final PdfColor _titleBorderColor = PdfColor.fromHex('#9E9E9E');
  static final PdfColor _tableBorderColor = PdfColor.fromHex('#1A1A1A');

  /// Generates and downloads the PDF. [data] must already be filtered.
  static Future<void> exportToPdf({
    required ReportTab tab,
    required ReportData data,
    required List<ReportColumn> columns,
    ReportSort? sort,
    String? selectedIsMilking,
    String? selectedIsPregnant,
    String? selectedShedLabel,
    DateTime? startDate,
    DateTime? endDate,
    bool groupByShed = true,
  }) async {
    final Uint8List bytes = await generatePdfBytes(
      tab: tab,
      data: data,
      columns: columns,
      sort: sort,
      selectedIsMilking: selectedIsMilking,
      selectedIsPregnant: selectedIsPregnant,
      selectedShedLabel: selectedShedLabel,
      startDate: startDate,
      endDate: endDate,
      groupByShed: groupByShed,
    );

    await FileDownloadHelper.download(
      bytes: bytes,
      fileName: buildFileName(tab, data),
      mimeType: 'application/pdf',
    );
  }

  /// Generates A4 portrait PDF bytes with 70 records per page (35 + 35).
  /// With no rows, a single page with an empty table is produced.
  static Future<Uint8List> generatePdfBytes({
    required ReportTab tab,
    required ReportData data,
    required List<ReportColumn> columns,
    ReportSort? sort,
    String? selectedIsMilking,
    String? selectedIsPregnant,
    String? selectedShedLabel,
    DateTime? startDate,
    DateTime? endDate,
    bool groupByShed = true,
  }) async {
    final String filterLabel = resolveFilterLabel(
      isMilking: selectedIsMilking,
      isPregnant: selectedIsPregnant,
    );
    final String downloadDateLabel =
        'Date: ${DateFormat('dd-MM-yyyy').format(DateTime.now())}';
    final String rangeLabel = tab.dateRangeLabel == null
        ? ''
        : formatDateRange(tab.dateRangeLabel!, startDate, endDate);

    final pw.Document pdf = pw.Document(
      title: tab.title,
      author: 'Ayushka Dairy & Livestock Management',
    );

    // Same layout as the screen: one table per shed only when grouping is
    // on, otherwise a single list numbered across all sheds.
    final List<ReportShedData> groups = groupByShed && data.sheds.isNotEmpty
        ? data.sheds
        : [ReportShedData(rows: _flatRows(data))];

    for (final ReportShedData group in groups) {
      final String locationLabel = _resolveLocationLabel(
        group: group,
        fallbackGaushala: data.gaushalaName,
        selectedShedLabel: selectedShedLabel,
      );
      final String title = [
        tab.title,
        locationLabel,
        if (filterLabel.isNotEmpty) filterLabel,
      ].join(' - ');
      final List<NumberedRow> rows = arrangeRows(group.rows, sort);
      final int pageCount =
          rows.isEmpty ? 1 : (rows.length / recordsPerPage).ceil();

      for (int pageIdx = 0; pageIdx < pageCount; pageIdx++) {
        final int pageStart = pageIdx * recordsPerPage;
        final List<NumberedRow> pageRecords =
            rows.skip(pageStart).take(recordsPerPage).toList();
        final List<NumberedRow> leftRecords =
            pageRecords.take(recordsPerTable).toList();
        final List<NumberedRow> rightRecords =
            pageRecords.skip(recordsPerTable).toList();

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(_pageMargin),
            build: (pw.Context context) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildTitleBox(title, downloadDateLabel, rangeLabel),
                  pw.SizedBox(height: 4),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.SizedBox(
                        width: _tableWidth,
                        child: _buildHalfTable(
                          columns: columns,
                          rows: leftRecords,
                        ),
                      ),
                      if (rightRecords.isNotEmpty)
                        pw.SizedBox(
                          width: _tableWidth,
                          child: _buildHalfTable(
                            columns: columns,
                            rows: rightRecords,
                          ),
                        )
                      else
                        pw.SizedBox(width: _tableWidth),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      }
    }

    return pdf.save();
  }

  /// All rows as one list. Falls back to the shed rows if the flat list is
  /// missing.
  static List<ReportRowData> _flatRows(ReportData data) => data.rows.isNotEmpty
      ? data.rows
      : [for (final s in data.sheds) ...s.rows];

  /// Label for the selected date range, or '' when no range is selected.
  static String formatDateRange(String label, DateTime? start, DateTime? end) {
    final DateFormat format = DateFormat('dd-MM-yyyy');
    if (start != null && end != null) {
      return '$label: ${format.format(start)} to ${format.format(end)}';
    }
    if (start != null) return '$label: from ${format.format(start)}';
    if (end != null) return '$label: up to ${format.format(end)}';
    return '';
  }

  /// `Delivery_Report_<yyyy-MM-dd>.pdf` using the report date (today if
  /// missing).
  static String buildFileName(ReportTab tab, ReportData data) {
    final DateTime date = parseReportDate(data.date) ?? DateTime.now();
    final String name = tab.title.replaceAll(' ', '_');
    return '${name}_${DateFormat('yyyy-MM-dd').format(date)}.pdf';
  }

  /// Milking / Pregnant filter labels, or '' when both are "all".
  static String resolveFilterLabel({String? isMilking, String? isPregnant}) {
    final String? m = isMilking?.trim().toLowerCase();
    final String? p = isPregnant?.trim().toLowerCase();
    return [
      if (m == 'true') 'Milking',
      if (m == 'false') 'Non-Milking',
      if (p == 'true') 'Pregnant',
      if (p == 'false') 'Non-Pregnant',
    ].join(' + ');
  }

  static pw.Widget _buildTitleBox(
    String title,
    String downloadDateLabel,
    String rangeLabel,
  ) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: _titleBorderColor, width: 0.9),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Expanded(
                child: pw.Align(
                  alignment: pw.Alignment.centerLeft,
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
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Text(
                downloadDateLabel,
                maxLines: 1,
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
            ],
          ),
          if (rangeLabel.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 2),
              child: pw.Text(
                rangeLabel,
                maxLines: 1,
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Column widths that always add up to the table width.
  static List<double> columnWidths(List<ReportColumn> columns) {
    bool isSr(ReportColumn c) => c.id == ReportColumn.srNoId;
    if (columns.every(isSr)) return [for (final _ in columns) _tableWidth];
    final double available =
        _tableWidth - (columns.any(isSr) ? _colSrWidth : 0);
    final double totalFlex = columns
        .where((c) => !isSr(c))
        .fold(0.0, (sum, c) => sum + c.pdfFlex);
    return [
      for (final c in columns)
        isSr(c) ? _colSrWidth : available * c.pdfFlex / totalFlex,
    ];
  }

  static pw.Widget _buildHalfTable({
    required List<ReportColumn> columns,
    required List<NumberedRow> rows,
  }) {
    final List<double> widths = columnWidths(columns);
    return pw.Table(
      border: pw.TableBorder.all(color: _tableBorderColor, width: 0.8),
      columnWidths: {
        for (int i = 0; i < widths.length; i++)
          i: pw.FixedColumnWidth(widths[i]),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _headerBg),
          children: [
            for (final c in columns)
              // Narrow columns get two-line headers to stay readable
              _buildHeaderCell(
                columns.length > 4 && c.id != ReportColumn.srNoId
                    ? c.label.replaceFirst(' ', '\n')
                    : c.label,
              ),
          ],
        ),
        for (final r in rows)
          pw.TableRow(
            children: [
              for (int i = 0; i < columns.length; i++)
                _buildDataCell(
                  columns[i].id == ReportColumn.srNoId
                      ? '${r.srNo}'
                      : fitText(r.row.cell(columns[i].id).text, widths[i]),
                ),
            ],
          ),
      ],
    );
  }

  /// Shortens text that would have to shrink below [_minFontSize] to fit.
  static String fitText(String text, double columnWidth) {
    // Average Helvetica Bold glyph is about 0.58 em wide
    final int maxChars =
        ((columnWidth - _cellPadding * 2) / (_minFontSize * 0.58)).floor();
    if (text.length <= maxChars) return text;
    return maxChars <= 3
        ? text.substring(0, maxChars < 1 ? 1 : maxChars)
        : '${text.substring(0, maxChars - 3).trimRight()}...';
  }

  static pw.Widget _buildHeaderCell(String label) {
    return pw.Container(
      height: _headerRowHeight,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: _cellPadding, vertical: 2),
      child: pw.FittedBox(
        fit: pw.BoxFit.scaleDown,
        child: pw.Text(
          label,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 12.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
      ),
    );
  }

  static pw.Widget _buildDataCell(String text) {
    return pw.Container(
      height: _dataRowHeight,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: _cellPadding),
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

  static String _resolveLocationLabel({
    required ReportShedData group,
    required String fallbackGaushala,
    String? selectedShedLabel,
  }) {
    final String shedName = group.shedName.trim();
    final String shedNumber = group.shedNumber.trim();
    final String gaushala = fallbackGaushala.trim();

    if (shedName.isNotEmpty && shedNumber.isNotEmpty) {
      if (shedName.toUpperCase() == shedNumber.toUpperCase() ||
          shedName.toUpperCase() == 'SHED $shedNumber'.toUpperCase()) {
        return shedName.toLowerCase().startsWith('gaushala')
            ? shedName
            : 'Gaushala $shedName';
      }
      final String base = shedName.toLowerCase().startsWith('gaushala')
          ? shedName
          : 'Gaushala $shedName';
      return '$base ( $shedNumber )';
    }

    if (shedName.isNotEmpty) {
      return shedName.toLowerCase().startsWith('gaushala')
          ? shedName
          : 'Gaushala $shedName';
    }

    if (shedNumber.isNotEmpty) {
      return 'Gaushala Shed $shedNumber';
    }

    if (selectedShedLabel != null && selectedShedLabel.trim().isNotEmpty) {
      return selectedShedLabel.trim();
    }

    return gaushala.isNotEmpty ? gaushala : 'All Sheds';
  }
}
