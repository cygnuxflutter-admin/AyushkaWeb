import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart';
import 'package:ayushka/app/core/utils/file_download_helper.dart';
import '../models/milk_matrix_model.dart';

/// Client-Side Excel (.xlsx) Exporter for Milk Summary Matrix
/// Includes Before/After Today vs Yesterday Variance calculation.
class MilkMatrixExcelExporter {
  MilkMatrixExcelExporter._();

  /// Exports the provided matrix rows and summary to a structured Excel spreadsheet
  /// with 2-tier headers, Day-Over-Day Variance (Today vs Yesterday),
  /// custom cell styles, thin borders, and automated download.
  static Future<void> exportToExcel({
    required List<MilkMatrixRow> rows,
    required List<String> dates,
    required MilkMatrixSummary summary,
    required String startDate,
    required String endDate,
    String? gaushalaName,
  }) async {
    final Workbook workbook = Workbook();
    final Worksheet sheet = workbook.worksheets[0];
    sheet.name = 'Milk Summary';

    // -------------------------------------------------------------------------
    // 1. CHRONOLOGICAL DATES & LATEST/PREVIOUS DATE FOR VARIANCE
    // -------------------------------------------------------------------------
    final sortedDates = List<String>.from(dates)..sort();
    final bool hasVariance = sortedDates.length >= 2;
    final String? latestDate = sortedDates.isNotEmpty ? sortedDates.last : null;
    final String? previousDate = hasVariance ? sortedDates[sortedDates.length - 2] : null;

    final String todayDisplay = latestDate != null ? _formatHeaderDate(latestDate, short: true) : '';
    final String yestDisplay = previousDate != null ? _formatHeaderDate(previousDate, short: true) : '';

    // -------------------------------------------------------------------------
    // 2. TIER 1 & TIER 2 HEADERS
    // -------------------------------------------------------------------------
    const int tier1Row = 1;
    const int tier2Row = 2;

    // Left frozen columns: COW, TAG, NAME
    // Column 1: COW
    final Range rCow = sheet.getRangeByIndex(tier1Row, 1, tier2Row, 1);
    rCow.merge();
    rCow.setText('COW');
    _applyHeaderStyle(rCow);

    // Column 2: TAG
    final Range rTag = sheet.getRangeByIndex(tier1Row, 2, tier2Row, 2);
    rTag.merge();
    rTag.setText('TAG');
    _applyHeaderStyle(rTag);

    // Column 3: CALF / COW NAME
    final Range rName = sheet.getRangeByIndex(tier1Row, 3, tier2Row, 3);
    rName.merge();
    rName.setText('NAME');
    _applyHeaderStyle(rName);

    // Grouped Date Columns
    int colIndex = 4;
    for (final dateStr in dates) {
      final formattedDate = _formatHeaderDate(dateStr);

      // Tier 1: Merged cell spanning Morning, Evening, Total (3 columns)
      final Range rDate = sheet.getRangeByIndex(tier1Row, colIndex, tier1Row, colIndex + 2);
      rDate.merge();
      rDate.setText(formattedDate);
      _applyHeaderStyle(rDate, isDateHeader: true);

      // Tier 2: Sub-headers (MORNING, EVENING, TOTAL)
      final Range rMorning = sheet.getRangeByIndex(tier2Row, colIndex);
      rMorning.setText('MORNING');
      _applySubHeaderStyle(rMorning);

      final Range rEvening = sheet.getRangeByIndex(tier2Row, colIndex + 1);
      rEvening.setText('EVENING');
      _applySubHeaderStyle(rEvening);

      final Range rTotal = sheet.getRangeByIndex(tier2Row, colIndex + 2);
      rTotal.setText('TOTAL');
      _applySubHeaderStyle(rTotal, isHighlight: true);

      colIndex += 3;
    }

    // Optional Day-Over-Day Variance Section (Today vs Yesterday)
    int? varianceColStart;
    if (hasVariance) {
      varianceColStart = colIndex;

      // Tier 1: Merged Header for Variance
      final Range rVarHeader = sheet.getRangeByIndex(tier1Row, varianceColStart, tier1Row, varianceColStart + 2);
      rVarHeader.merge();
      rVarHeader.setText('VARIANCE ($todayDisplay vs $yestDisplay)');
      _applyHeaderStyle(rVarHeader, isVarianceHeader: true);

      // Tier 2: BEFORE (Yesterday), AFTER (Today), and DIFF (+/-)
      final Range rBefore = sheet.getRangeByIndex(tier2Row, varianceColStart);
      rBefore.setText('BEFORE ($yestDisplay)');
      _applySubHeaderStyle(rBefore);

      final Range rAfter = sheet.getRangeByIndex(tier2Row, varianceColStart + 1);
      rAfter.setText('AFTER ($todayDisplay)');
      _applySubHeaderStyle(rAfter);

      final Range rDiff = sheet.getRangeByIndex(tier2Row, varianceColStart + 2);
      rDiff.setText('DIFF (+/-)');
      _applySubHeaderStyle(rDiff, isHighlight: true);

      colIndex += 3;
    }

    // Rightmost Column: OVERALL TOTAL (L)
    final int totalColIndex = colIndex;
    final Range rGrandTotal = sheet.getRangeByIndex(tier1Row, totalColIndex, tier2Row, totalColIndex);
    rGrandTotal.merge();
    rGrandTotal.setText('TOTAL (L)');
    _applyHeaderStyle(rGrandTotal, isHighlight: true);

    // -------------------------------------------------------------------------
    // 3. DATA ROWS
    // -------------------------------------------------------------------------
    int currentRow = 3;
    for (final row in rows) {
      final bool isAlt = (currentRow % 2 == 0);
      final String rowBgColor = isAlt ? '#F4F7F2' : '#FFFFFF';

      // Cow Cattle ID
      final Range cCow = sheet.getRangeByIndex(currentRow, 1);
      cCow.setText(row.cattleId.isNotEmpty ? row.cattleId : '-');
      _applyDataCellStyle(cCow, bgColor: rowBgColor, hAlign: HAlignType.center, isBold: true);

      // Tag ID
      final Range cTag = sheet.getRangeByIndex(currentRow, 2);
      cTag.setText(row.tagId.isNotEmpty ? row.tagId : '-');
      _applyDataCellStyle(cTag, bgColor: rowBgColor, hAlign: HAlignType.center);

      // Calf Name
      final Range cName = sheet.getRangeByIndex(currentRow, 3);
      cName.setText(row.calfName.isNotEmpty ? row.calfName : '-');
      _applyDataCellStyle(cName, bgColor: rowBgColor, hAlign: HAlignType.left);

      // Shift values for each date
      int dCol = 4;
      for (final dateStr in dates) {
        final entry = row.getEntryForDate(dateStr);

        // Morning
        final Range cM = sheet.getRangeByIndex(currentRow, dCol);
        cM.setNumber(entry.morning);
        cM.numberFormat = '0.0';
        _applyDataCellStyle(cM, bgColor: rowBgColor, hAlign: HAlignType.right);

        // Evening
        final Range cE = sheet.getRangeByIndex(currentRow, dCol + 1);
        cE.setNumber(entry.evening);
        cE.numberFormat = '0.0';
        _applyDataCellStyle(cE, bgColor: rowBgColor, hAlign: HAlignType.right);

        // Daily Total (bold + subtle emerald tint)
        final Range cT = sheet.getRangeByIndex(currentRow, dCol + 2);
        cT.setNumber(entry.total);
        cT.numberFormat = '0.0';
        _applyDataCellStyle(cT, bgColor: isAlt ? '#E7EFE4' : '#EDF4EA', hAlign: HAlignType.right, isBold: true);

        dCol += 3;
      }

      // Variance columns (Before, After, Diff)
      if (hasVariance && varianceColStart != null) {
        final yestVal = row.getEntryForDate(previousDate!).total;
        final todayVal = row.getEntryForDate(latestDate!).total;
        final diff = todayVal - yestVal;

        // BEFORE (Yesterday)
        final Range cBefore = sheet.getRangeByIndex(currentRow, varianceColStart);
        cBefore.setNumber(yestVal);
        cBefore.numberFormat = '0.00';
        _applyDataCellStyle(cBefore, bgColor: rowBgColor, hAlign: HAlignType.right);

        // AFTER (Today)
        final Range cAfter = sheet.getRangeByIndex(currentRow, varianceColStart + 1);
        cAfter.setNumber(todayVal);
        cAfter.numberFormat = '0.00';
        _applyDataCellStyle(cAfter, bgColor: rowBgColor, hAlign: HAlignType.right);

        // DIFF (+/-) formatted like: "+ ( 0.66 )" or "- ( 23.00 )"
        final Range cDiff = sheet.getRangeByIndex(currentRow, varianceColStart + 2);
        final diffStr = row.formatDailyVariance(latestDate, previousDate);
        cDiff.setText(diffStr);
        final bool isPositive = diff >= 0;
        final String diffBg = isPositive ? (isAlt ? '#E4F4E1' : '#EBF7E9') : (isAlt ? '#FDE9E7' : '#FDF0EE');
        final String diffTextColor = isPositive ? '#165B12' : '#C5221F';
        _applyDataCellStyle(
          cDiff,
          bgColor: diffBg,
          textColor: diffTextColor,
          hAlign: HAlignType.center,
          isBold: true,
        );
      }

      // Cow's Grand Total across date range
      final Range cRowTotal = sheet.getRangeByIndex(currentRow, totalColIndex);
      cRowTotal.setNumber(row.totalMilk);
      cRowTotal.numberFormat = '0.0';
      _applyDataCellStyle(cRowTotal, bgColor: isAlt ? '#E1EDE0' : '#E8F3E5', hAlign: HAlignType.right, isBold: true);

      currentRow++;
    }

    // -------------------------------------------------------------------------
    // 4. BOTTOM SUMMARY ROW
    // -------------------------------------------------------------------------
    final int summaryRow = currentRow;
    const String summaryBg = '#D2E5CE';

    // Merged Label "TOTAL YIELD (L)" spanning columns 1 to 3
    final Range rSumLabel = sheet.getRangeByIndex(summaryRow, 1, summaryRow, 3);
    rSumLabel.merge();
    rSumLabel.setText('TOTAL YIELD (L)');
    _applyDataCellStyle(rSumLabel, bgColor: summaryBg, hAlign: HAlignType.center, isBold: true);

    // Day-wise totals
    int sCol = 4;
    for (final dateStr in dates) {
      final daySummary = summary.getDayTotal(dateStr);

      final Range cSumM = sheet.getRangeByIndex(summaryRow, sCol);
      cSumM.setNumber(daySummary.morning);
      cSumM.numberFormat = '0.0';
      _applyDataCellStyle(cSumM, bgColor: summaryBg, hAlign: HAlignType.right, isBold: true);

      final Range cSumE = sheet.getRangeByIndex(summaryRow, sCol + 1);
      cSumE.setNumber(daySummary.evening);
      cSumE.numberFormat = '0.0';
      _applyDataCellStyle(cSumE, bgColor: summaryBg, hAlign: HAlignType.right, isBold: true);

      final Range cSumT = sheet.getRangeByIndex(summaryRow, sCol + 2);
      cSumT.setNumber(daySummary.total);
      cSumT.numberFormat = '0.0';
      _applyDataCellStyle(cSumT, bgColor: '#C2DEC0', hAlign: HAlignType.right, isBold: true);

      sCol += 3;
    }

    // Summary row for Variance columns
    if (hasVariance && varianceColStart != null) {
      final summaryYest = summary.getDayTotal(previousDate!).total;
      final summaryToday = summary.getDayTotal(latestDate!).total;
      final summaryDiff = summaryToday - summaryYest;

      // Summary BEFORE
      final Range sBefore = sheet.getRangeByIndex(summaryRow, varianceColStart);
      sBefore.setNumber(summaryYest);
      sBefore.numberFormat = '0.00';
      _applyDataCellStyle(sBefore, bgColor: summaryBg, hAlign: HAlignType.right, isBold: true);

      // Summary AFTER
      final Range sAfter = sheet.getRangeByIndex(summaryRow, varianceColStart + 1);
      sAfter.setNumber(summaryToday);
      sAfter.numberFormat = '0.00';
      _applyDataCellStyle(sAfter, bgColor: summaryBg, hAlign: HAlignType.right, isBold: true);

      // Summary DIFF (+/-)
      final Range sDiff = sheet.getRangeByIndex(summaryRow, varianceColStart + 2);
      sDiff.setText(summary.formatDailyVariance(latestDate, previousDate));
      final bool isPos = summaryDiff >= 0;
      _applyDataCellStyle(
        sDiff,
        bgColor: isPos ? '#C2DEC0' : '#F7D6D4',
        textColor: isPos ? '#124B0E' : '#B71C1C',
        hAlign: HAlignType.center,
        isBold: true,
      );
    }

    // Grand total of all cows and all dates
    final Range rSumGrand = sheet.getRangeByIndex(summaryRow, totalColIndex);
    rSumGrand.setNumber(summary.totalMilk);
    rSumGrand.numberFormat = '0.0';
    _applyDataCellStyle(rSumGrand, bgColor: '#B3D6B0', hAlign: HAlignType.right, isBold: true);

    // -------------------------------------------------------------------------
    // 5. COLUMN WIDTHS & PADDING
    // -------------------------------------------------------------------------
    sheet.setColumnWidthInPixels(1, 80); // COW
    sheet.setColumnWidthInPixels(2, 70); // TAG
    sheet.setColumnWidthInPixels(3, 110); // NAME
    for (int c = 4; c < totalColIndex; c++) {
      if (hasVariance && varianceColStart != null && c >= varianceColStart) {
        sheet.setColumnWidthInPixels(c, 100); // Variance columns (BEFORE, AFTER, DIFF)
      } else {
        sheet.setColumnWidthInPixels(c, 88); // Each shift column
      }
    }
    sheet.setColumnWidthInPixels(totalColIndex, 95); // Grand Total

    // Set row heights
    sheet.setRowHeightInPixels(tier1Row, 28);
    sheet.setRowHeightInPixels(tier2Row, 24);
    for (int r = 3; r <= summaryRow; r++) {
      sheet.setRowHeightInPixels(r, 22);
    }

    // -------------------------------------------------------------------------
    // 6. SAVE & TRIGGER DOWNLOAD VIA WEB BLOB
    // -------------------------------------------------------------------------
    final List<int> bytes = workbook.saveAsStream();
    workbook.dispose();

    final String safeStart = startDate.replaceAll(':', '-');
    final String safeEnd = endDate.replaceAll(':', '-');
    final String fileName = 'Milk_Summary_${safeStart}_to_$safeEnd.xlsx';

    await FileDownloadHelper.download(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }

  // ---------------------------------------------------------------------------
  // STYLING HELPERS
  // ---------------------------------------------------------------------------

  static void _applyHeaderStyle(
    Range range, {
    bool isDateHeader = false,
    bool isHighlight = false,
    bool isVarianceHeader = false,
  }) {
    range.cellStyle.bold = true;
    range.cellStyle.fontSize = 10;
    range.cellStyle.fontColor = '#FFFFFF';
    if (isVarianceHeader) {
      range.cellStyle.backColor = '#1C4436'; // Rich dark teal-forest for variance
    } else if (isHighlight) {
      range.cellStyle.backColor = '#1C3E1B';
    } else if (isDateHeader) {
      range.cellStyle.backColor = '#243F21';
    } else {
      range.cellStyle.backColor = '#162514';
    }
    range.cellStyle.hAlign = HAlignType.center;
    range.cellStyle.vAlign = VAlignType.center;
    _setCellBorders(range, borderColor: '#395335');
  }

  static void _applySubHeaderStyle(Range range, {bool isHighlight = false}) {
    range.cellStyle.bold = true;
    range.cellStyle.fontSize = 9;
    range.cellStyle.fontColor = '#FFFFFF';
    range.cellStyle.backColor = isHighlight ? '#2D562A' : '#314C2D';
    range.cellStyle.hAlign = HAlignType.center;
    range.cellStyle.vAlign = VAlignType.center;
    _setCellBorders(range, borderColor: '#486944');
  }

  static void _applyDataCellStyle(
    Range range, {
    required String bgColor,
    String textColor = '#1F2937',
    required HAlignType hAlign,
    bool isBold = false,
  }) {
    range.cellStyle.fontSize = 9;
    range.cellStyle.bold = isBold;
    range.cellStyle.backColor = bgColor;
    range.cellStyle.fontColor = textColor;
    range.cellStyle.hAlign = hAlign;
    range.cellStyle.vAlign = VAlignType.center;
    _setCellBorders(range, borderColor: '#D7DFD6');
  }

  static void _setCellBorders(Range range, {String borderColor = '#CCCCCC'}) {
    range.cellStyle.borders.all.lineStyle = LineStyle.thin;
    range.cellStyle.borders.all.color = borderColor;
  }

  static String _formatHeaderDate(String rawDate, {bool short = false}) {
    try {
      final parsed = DateTime.parse(rawDate.trim());
      return DateFormat(short ? 'dd MMM' : 'dd MMM yyyy').format(parsed);
    } catch (_) {
      return rawDate;
    }
  }
}
