import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:ayushka/app/data/models/cow_model.dart';
import 'package:ayushka/app/data/models/worker_model.dart';
import 'package:ayushka/modules/milk/models/milk_bulk_import_model.dart';
import 'package:ayushka/modules/milk/utils/milk_excel_import_parser.dart';
import 'package:ayushka/modules/milk/utils/milk_template_excel_generator.dart';

void main() {
  group('MilkBulkImportResult Model Tests', () {
    test('Parses API spec sample success response accurately', () {
      final sampleResponse = {
        "success": true,
        "message": "Import completed: 15 milk production records imported successfully, 1 rows failed",
        "data": {
          "totalRows": 16,
          "importedCount": 15,
          "failedCount": 1,
          "imported": [
            {
              "row": 2,
              "tag_id": "001",
              "date": "2026-10-26",
              "shift": "morning",
              "quantity": 5.5
            }
          ],
          "errors": [
            {
              "row": 16,
              "tag_id": "999",
              "error": "Cow with Tag ID '999' not found in database"
            }
          ]
        }
      };

      final result = MilkBulkImportResult.fromJson(sampleResponse);

      expect(result.success, true);
      expect(result.totalRows, 16);
      expect(result.importedCount, 15);
      expect(result.failedCount, 1);
      expect(result.imported.length, 1);
      expect(result.errors.length, 1);

      // Verify imported record
      final importedItem = result.imported.first;
      expect(importedItem.row, 2);
      expect(importedItem.tagId, "001");
      expect(importedItem.date, "2026-10-26");
      expect(importedItem.shift, "morning");
      expect(importedItem.quantity, 5.5);

      // Verify error item
      final errorItem = result.errors.first;
      expect(errorItem.row, 16);
      expect(errorItem.tagId, "999");
      expect(errorItem.error, "Cow with Tag ID '999' not found in database");
    });

    test('Handles 100% successful import with no errors', () {
      final json = {
        "success": true,
        "message": "Import completed: 25 milk production records imported successfully, 0 rows failed",
        "data": {
          "totalRows": 25,
          "importedCount": 25,
          "failedCount": 0,
          "imported": [
            {"row": 1, "tag_id": "TAG-101", "date": "2026-10-26", "shift": "morning", "quantity": 8.0},
            {"row": 2, "tag_id": "TAG-102", "date": "2026-10-26", "shift": "morning", "quantity": 10.5}
          ],
          "errors": []
        }
      };

      final result = MilkBulkImportResult.fromJson(json);

      expect(result.success, true);
      expect(result.totalRows, 25);
      expect(result.importedCount, 25);
      expect(result.failedCount, 0);
      expect(result.errors.isEmpty, true);
      expect(result.imported.length, 2);
    });

    test('Handles empty and malformed json gracefully', () {
      final result = MilkBulkImportResult.fromJson({});

      expect(result.success, false);
      expect(result.totalRows, 0);
      expect(result.importedCount, 0);
      expect(result.failedCount, 0);
      expect(result.imported.isEmpty, true);
      expect(result.errors.isEmpty, true);
    });

    test('Correctly handles snake_case and camelCase field variations in error list', () {
      final json = {
        "success": true,
        "data": {
          "total_rows": 3,
          "imported_count": 1,
          "failed_count": 2,
          "errors": [
            {"row": "4", "tagId": "COW-04", "message": "Milking worker not found"},
            {"row": "5", "cattleTag": "COW-05", "reason": "Invalid quantity format"}
          ]
        }
      };

      final result = MilkBulkImportResult.fromJson(json);

      expect(result.totalRows, 3);
      expect(result.importedCount, 1);
      expect(result.failedCount, 2);
      expect(result.errors.length, 2);

      expect(result.errors[0].row, 4);
      expect(result.errors[0].tagId, "COW-04");
      expect(result.errors[0].error, "Milking worker not found");

      expect(result.errors[1].row, 5);
      expect(result.errors[1].tagId, "COW-05");
      expect(result.errors[1].error, "Invalid quantity format");
    });
  });

  group('MilkTemplateExcelGenerator & Parser Tests', () {
    test('Generates valid XLSX bytes containing active cows and headers', () async {
      final cow = CowModel.fromJson({
        '_id': 'cow_001',
        'tag_id': 'JARSHI001',
        'calf_name': 'Lakshmi',
        'gender': 'female',
        'is_active': true,
      });

      const worker = WorkerModel(
        id: 'worker_001',
        name: 'Ramesh Patel',
        gaushalaId: 'gau-01',
        departmentId: 'dept-01',
        isActive: true,
      );

      final bytes = await MilkTemplateExcelGenerator.generateTemplate(
        cows: [cow],
        workers: [worker],
        gaushalaName: 'Navsari Gaushala',
        date: '2026-10-26',
        shift: 'morning',
      );

      expect(bytes.isNotEmpty, true);
      // Valid zip/xlsx magic bytes: PK (0x50, 0x4B)
      expect(bytes[0], 0x50);
      expect(bytes[1], 0x4B);

      // Verify parser can read generated XLSX
      final parsed = MilkExcelImportParser.parseRecords(
        fileBytes: bytes,
        fileName: 'milk_production_template_2026-10-26_morning.xlsx',
      );

      expect(parsed.isNotEmpty, true);
      expect(parsed.first['tag_id'], 'JARSHI001');
    });

    test('Parses CSV milk production records correctly', () {
      const csvContent = '''Tag ID,Cattle Name,Date,Shift,Quantity,Milking Worker,Remarks
JARSHI001,Lakshmi,2026-10-26,morning,5.5,Ramesh,Normal yield
999,Unknown,2026-10-26,morning,0.0,Ramesh,No yield
''';
      final bytes = utf8.encode(csvContent);

      final parsed = MilkExcelImportParser.parseRecords(
        fileBytes: bytes,
        fileName: 'milk_test.csv',
      );

      expect(parsed.length, 2);
      expect(parsed[0]['tag_id'], 'JARSHI001');
      expect(parsed[0]['quantity'], '5.5');
      expect(parsed[0]['shift'], 'morning');
      expect(parsed[1]['tag_id'], '999');
      expect(parsed[1]['quantity'], '0.0');
    });
  });
}

