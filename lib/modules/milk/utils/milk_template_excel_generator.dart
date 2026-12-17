import 'package:syncfusion_flutter_xlsio/xlsio.dart';
import 'package:ayushka/app/data/models/cow_model.dart';
import 'package:ayushka/app/data/models/worker_model.dart';

/// Client-Side Excel (.xlsx) Template Generator for Milk Production Import.
/// Generates a structured spreadsheet with pre-populated active herd tags,
/// dropdown data validations for shifts and workers, and pre-formatted columns.
class MilkTemplateExcelGenerator {
  MilkTemplateExcelGenerator._();

  /// Generates the dynamic Excel template (.xlsx) file bytes.
  static Future<List<int>> generateTemplate({
    required List<CowModel> cows,
    required List<WorkerModel> workers,
    required String gaushalaName,
    required String date,
    required String shift,
  }) async {
    final Workbook workbook = Workbook();
    final Worksheet sheet = workbook.worksheets[0];
    sheet.name = 'Milk Production Entry';

    // Header Titles
    final List<String> headers = [
      'Tag ID',
      'Cattle Name',
      'Date (YYYY-MM-DD)',
      'Shift',
      'Quantity (Liters)',
      'Milking Worker',
      'Gaushala',
      'Remarks',
    ];

    // 1. Write Header Row (Row 1)
    const int headerRow = 1;
    for (int i = 0; i < headers.length; i++) {
      final Range cell = sheet.getRangeByIndex(headerRow, i + 1);
      cell.setText(headers[i]);
      cell.cellStyle.bold = true;
      cell.cellStyle.backColor = '#2E7D32';
      cell.cellStyle.fontColor = '#FFFFFF';
      cell.cellStyle.fontSize = 11;
      cell.cellStyle.hAlign = HAlignType.center;
      cell.cellStyle.vAlign = VAlignType.center;
      _applyBorders(cell);
    }

    // 2. Populate Rows with Herd Records (or a sample row if no cows provided)
    int currentRow = headerRow + 1;
    final cleanShift = (shift.isEmpty || shift.toLowerCase() == 'all')
        ? 'morning'
        : shift.toLowerCase();

    if (cows.isNotEmpty) {
      for (final cow in cows) {
        final Range rTag = sheet.getRangeByIndex(currentRow, 1);
        rTag.setText(cow.tagId);
        rTag.cellStyle.hAlign = HAlignType.center;
        _applyBorders(rTag);

        final Range rName = sheet.getRangeByIndex(currentRow, 2);
        rName.setText(cow.calfName ?? cow.tagId);
        _applyBorders(rName);

        final Range rDate = sheet.getRangeByIndex(currentRow, 3);
        rDate.setText(date);
        rDate.cellStyle.hAlign = HAlignType.center;
        _applyBorders(rDate);

        final Range rShift = sheet.getRangeByIndex(currentRow, 4);
        rShift.setText(cleanShift);
        rShift.cellStyle.hAlign = HAlignType.center;
        _applyBorders(rShift);

        // Quantity (empty for user to input)
        final Range rQty = sheet.getRangeByIndex(currentRow, 5);
        rQty.cellStyle.hAlign = HAlignType.right;
        _applyBorders(rQty);

        // Worker (empty or default worker)
        final Range rWorker = sheet.getRangeByIndex(currentRow, 6);
        _applyBorders(rWorker);

        // Gaushala Name
        final Range rGau = sheet.getRangeByIndex(currentRow, 7);
        rGau.setText(gaushalaName);
        _applyBorders(rGau);

        // Remarks
        final Range rRemarks = sheet.getRangeByIndex(currentRow, 8);
        _applyBorders(rRemarks);

        currentRow++;
      }
    } else {
      // Fallback sample row
      sheet.getRangeByIndex(currentRow, 1).setText('001');
      sheet.getRangeByIndex(currentRow, 2).setText('Gauri');
      sheet.getRangeByIndex(currentRow, 3).setText(date);
      sheet.getRangeByIndex(currentRow, 4).setText(cleanShift);
      sheet.getRangeByIndex(currentRow, 5).setNumber(5.5);
      sheet.getRangeByIndex(currentRow, 6).setText(workers.isNotEmpty ? workers.first.name : 'Worker');
      sheet.getRangeByIndex(currentRow, 7).setText(gaushalaName);
      sheet.getRangeByIndex(currentRow, 8).setText('Sample Entry');
      for (int c = 1; c <= 8; c++) {
        _applyBorders(sheet.getRangeByIndex(currentRow, c));
      }
      currentRow++;
    }

    // 3. Dropdown Validation for Shifts (Column 4: D2:D{maxRow})
    final int maxValidationRow = currentRow + 50;
    try {
      final Range shiftRange = sheet.getRangeByName('D2:D$maxValidationRow');
      final DataValidation shiftValidation = shiftRange.dataValidation;
      shiftValidation.allowType = ExcelDataValidationType.user;
      shiftValidation.listOfValues = ['morning', 'evening'];
    } catch (_) {
      // Ignore validation setup if not supported by current sheet configuration
    }

    // 4. Dropdown Validation for Workers (Column 6: F2:F{maxRow})
    if (workers.isNotEmpty) {
      try {
        final workerNames = workers.map((w) => w.name.trim()).where((n) => n.isNotEmpty).toList();
        if (workerNames.isNotEmpty) {
          final Range workerRange = sheet.getRangeByName('F2:F$maxValidationRow');
          final DataValidation workerValidation = workerRange.dataValidation;
          workerValidation.allowType = ExcelDataValidationType.user;
          workerValidation.listOfValues = workerNames;
        }
      } catch (_) {
        // Ignore validation setup if not supported
      }
    }

    // 5. Column Widths
    sheet.setColumnWidthInPixels(1, 130); // Tag ID
    sheet.setColumnWidthInPixels(2, 160); // Cattle Name
    sheet.setColumnWidthInPixels(3, 140); // Date
    sheet.setColumnWidthInPixels(4, 110); // Shift
    sheet.setColumnWidthInPixels(5, 140); // Quantity
    sheet.setColumnWidthInPixels(6, 170); // Worker
    sheet.setColumnWidthInPixels(7, 180); // Gaushala
    sheet.setColumnWidthInPixels(8, 200); // Remarks

    final List<int> bytes = workbook.saveAsStream();
    workbook.dispose();
    return bytes;
  }

  static void _applyBorders(Range range) {
    range.cellStyle.borders.all.lineStyle = LineStyle.thin;
    range.cellStyle.borders.all.color = '#BDBDBD';
  }
}
