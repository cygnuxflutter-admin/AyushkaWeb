import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/file_download_helper.dart';
import '../../data/models/cow_pregnant_report_model.dart';

/// Client-Side PDF Exporter for Cattle Type & Pregnant Report.
///
/// Generates an A4 Portrait printable two-table side-by-side PDF matching the
/// Milk Production Report layout:
/// - Left Table: records 1..35 (SL. No., Cow I'D, PREG. Time)
/// - Right Table: records 36..70 (SL. No., Cow I'D, PREG. Time)
/// - Continues with the same 70-record layout on subsequent pages when > 70
/// - Title bar: `<Type> - <Shed / Gaushala>`
/// - Bold fonts, equal row heights, and aligned columns
class CowPregnantReportPdfExporter {
  CowPregnantReportPdfExporter._();

  static const int recordsPerTable = 35;
  static const int recordsPerPage = recordsPerTable * 2; // 70

  // A4 Portrait: 595.28 x 841.89 pt. With 12 pt margins:
  // Printable width = 571.28 pt = 276 pt (Left) + 19.28 pt (Gap) + 276 pt (Right)
  static const double _pageMargin = 12.0;
  static const double _tableWidth = 276.0;
  static const double _colSlWidth = 50.0;
  static const double _colCowIdWidth = 84.0;
  static const double _colPregTimeWidth = 142.0;
  static const double _headerRowHeight = 28.0;
  static const double _dataRowHeight = 20.5;

  static final PdfColor _headerBg = PdfColor.fromHex('#EDEDED');
  static final PdfColor _titleBorderColor = PdfColor.fromHex('#9E9E9E');
  static final PdfColor _tableBorderColor = PdfColor.fromHex('#1A1A1A');

  /// Generates and downloads the PDF report for the provided [report].
  static Future<void> exportToPdf({
    required CowPregnantReportModel report,
    String? selectedIsMilking,
    String? selectedIsPregnant,
    String? selectedShedLabel,
  }) async {
    final Uint8List bytes = await generatePdfBytes(
      report: report,
      selectedIsMilking: selectedIsMilking,
      selectedIsPregnant: selectedIsPregnant,
      selectedShedLabel: selectedShedLabel,
    );

    final String rawDate = report.date.trim().isNotEmpty
        ? report.date.trim()
        : (report.displayDate.trim().isNotEmpty
            ? report.displayDate.trim()
            : 'report');
    final String safeDate = rawDate.replaceAll(':', '-');
    final String fileName = 'Pregnant_Cattle_List_$safeDate.pdf';

    await FileDownloadHelper.download(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'application/pdf',
    );
  }

  /// Generates A4 Portrait PDF bytes with 70 records per page (35 left + 35 right).
  static Future<Uint8List> generatePdfBytes({
    required CowPregnantReportModel report,
    String? selectedIsMilking,
    String? selectedIsPregnant,
    String? selectedShedLabel,
  }) async {
    final String filterLabel = _resolveFilterLabel(
      isMilking: selectedIsMilking ?? report.filters?.isMilking,
      isPregnant: selectedIsPregnant ?? report.filters?.isPregnant,
    );
    final String downloadDateLabel = formatDownloadDate(DateTime.now());

    final pw.Document pdf = pw.Document(
      title: '$filterLabel - Pregnant Cattle Report',
      author: 'Ayushka Dairy & Livestock Management',
    );

    final List<ShedReportGroup> groups = report.sheds.isNotEmpty
        ? report.sheds
        : [
            ShedReportGroup(
              shedName: selectedShedLabel ?? report.gaushalaName,
              shedNumber: report.filters?.shed?.shedNumber ?? '',
              totalCows: report.rows.length,
              rows: report.rows,
            ),
          ];

    for (final ShedReportGroup group in groups) {
      final String locationLabel = _resolveLocationLabel(
        group: group,
        fallbackGaushala: report.gaushalaName,
        selectedShedLabel: selectedShedLabel,
      );
      final String sectionTitle = '$filterLabel - $locationLabel';
      final List<CowPregnantReportRow> groupRows = group.rows;

      final int pageCount = groupRows.isEmpty
          ? 1
          : (groupRows.length / recordsPerPage).ceil();

      for (int pageIdx = 0; pageIdx < pageCount; pageIdx++) {
        final int pageStart = pageIdx * recordsPerPage;
        final int pageEnd = (pageStart + recordsPerPage) < groupRows.length
            ? pageStart + recordsPerPage
            : groupRows.length;
        final List<CowPregnantReportRow> pageRecords = pageStart < pageEnd
            ? groupRows.sublist(pageStart, pageEnd)
            : const <CowPregnantReportRow>[];

        final int leftEnd = pageRecords.length < recordsPerTable
            ? pageRecords.length
            : recordsPerTable;
        final List<CowPregnantReportRow> leftRecords =
            pageRecords.sublist(0, leftEnd);
        final List<CowPregnantReportRow> rightRecords =
            pageRecords.length > recordsPerTable
                ? pageRecords.sublist(recordsPerTable)
                : const <CowPregnantReportRow>[];

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(_pageMargin),
            build: (pw.Context context) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildTitleBox(sectionTitle, downloadDateLabel),
                  pw.SizedBox(height: 4),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.SizedBox(
                        width: _tableWidth,
                        child: _buildHalfTable(
                          rows: leftRecords,
                          startSerialNo: pageStart + 1,
                          targetRowCount: leftRecords.length,
                        ),
                      ),
                      pw.SizedBox(
                        width: _tableWidth,
                        child: _buildHalfTable(
                          rows: rightRecords,
                          startSerialNo: pageStart + recordsPerTable + 1,
                          targetRowCount: leftRecords.length,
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
    }

    return pdf.save();
  }

  static String formatDownloadDate(DateTime date) {
    return 'Date: ${DateFormat('dd-MM-yyyy').format(date)}';
  }

  static pw.Widget _buildTitleBox(String title, String downloadDateLabel) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: _titleBorderColor, width: 0.9),
      ),
      child: pw.Row(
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
    );
  }

  static pw.Widget _buildHalfTable({
    required List<CowPregnantReportRow> rows,
    required int startSerialNo,
    required int targetRowCount,
  }) {
    final List<pw.TableRow> tableRows = <pw.TableRow>[
      pw.TableRow(
        decoration: pw.BoxDecoration(color: _headerBg),
        children: [
          _buildHeaderCell('SL. No.'),
          _buildHeaderCell("Cow I'D"),
          _buildHeaderCell('PREG. Time'),
        ],
      ),
    ];

    for (int i = 0; i < targetRowCount; i++) {
      if (i < rows.length) {
        final CowPregnantReportRow row = rows[i];
        final int sl = row.slNo > 0 ? row.slNo : (startSerialNo + i);
        tableRows.add(
          pw.TableRow(
            children: [
              _buildDataCell('$sl'),
              _buildDataCell(row.displayCattleId),
              _buildDataCell(row.displayPregTime),
            ],
          ),
        );
      } else {
        tableRows.add(
          pw.TableRow(
            children: [
              _buildDataCell(''),
              _buildDataCell(''),
              _buildDataCell(''),
            ],
          ),
        );
      }
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _tableBorderColor, width: 0.8),
      columnWidths: const {
        0: pw.FixedColumnWidth(_colSlWidth),
        1: pw.FixedColumnWidth(_colCowIdWidth),
        2: pw.FixedColumnWidth(_colPregTimeWidth),
      },
      children: tableRows,
    );
  }

  static pw.Widget _buildHeaderCell(String label) {
    return pw.Container(
      height: _headerRowHeight,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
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
      padding: const pw.EdgeInsets.symmetric(horizontal: 4),
      child: text.isEmpty
          ? pw.SizedBox.shrink()
          : pw.FittedBox(
              fit: pw.BoxFit.scaleDown,
              child: pw.Text(
                text,
                textAlign: pw.TextAlign.center,
                maxLines: 1,
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
            ),
    );
  }

  static String _resolveFilterLabel({
    String? isMilking,
    String? isPregnant,
  }) {
    final List<String> parts = [];
    final m = isMilking?.trim().toLowerCase();
    final p = isPregnant?.trim().toLowerCase();
    if (m == 'true') {
      parts.add('Milking');
    } else if (m == 'false') {
      parts.add('Non-Milking');
    }
    if (p == 'true') {
      parts.add('Pregnant');
    } else if (p == 'false') {
      parts.add('Non-Pregnant');
    }
    if (parts.isEmpty) return 'All Cattle';
    return parts.join(' + ');
  }

  static String _resolveLocationLabel({
    required ShedReportGroup group,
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
