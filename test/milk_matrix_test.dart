import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/modules/milk/controllers/milk_summary_controller.dart';
import 'package:ayushka/modules/milk/models/milk_matrix_model.dart';
import 'package:ayushka/modules/milk/services/milk_api_service.dart';
import 'package:ayushka/modules/milk/views/widgets/custom_date_range_picker_dialog.dart';
import 'package:ayushka/modules/milk/views/widgets/milk_matrix_table_widget.dart';

class _FakeMilkApiService extends GetxService implements MilkApiService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGaushalaService extends GetxService implements GaushalaSessionService {
  @override
  String get selectedGaushalaId => 'g1';
  @override
  String get selectedGaushalaName => 'Gau 1';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStorageService extends GetxService implements StorageService {
  @override
  UserModel? getUser() => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Milk Production Matrix - Model & Parsing Tests', () {
    const sampleApiResponse = {
      "success": true,
      "message": "Milk production matrix fetched successfully",
      "data": {
        "startDate": "2026-10-20",
        "endDate": "2026-10-26",
        "totalDays": 7,
        "dates": [
          "2026-10-26",
          "2026-10-25",
          "2026-10-24",
          "2026-10-23",
          "2026-10-22",
          "2026-10-21",
          "2026-10-20"
        ],
        "columns": [
          {
            "date": "2026-10-26",
            "displayDate": "2026-10-26",
            "shifts": ["morning", "evening"]
          }
        ],
        "rows": [
          {
            "cowId": "651f8a111",
            "cattleId": "001",
            "tag_id": "01",
            "calf_name": "Gauri",
            "totalMilk": 13.8,
            "entries": {
              "2026-10-26": {"morning": 4.8, "evening": 0.0, "total": 4.8},
              "2026-10-25": {"morning": 5.0, "evening": 4.0, "total": 9.0}
            }
          },
          {
            "cowId": "651f8a222",
            "cattleId": "03",
            "tag_id": "15",
            "calf_name": "Kamdhenu",
            "totalMilk": 16.5,
            "entries": {
              "2026-10-26": {"morning": 6.0, "evening": 5.0, "total": 11.0},
              "2026-10-25": {"morning": 3.0, "evening": 2.5, "total": 5.5}
            }
          },
          {
            "cowId": "651f8a333",
            "cattleId": "05",
            "tag_id": "02",
            "calf_name": "Nandini",
            "totalMilk": 10.0,
            "entries": {
              "2026-10-26": {"morning": 3.0, "evening": 2.0, "total": 5.0},
              "2026-10-25": {"morning": 2.5, "evening": 2.5, "total": 5.0}
            }
          }
        ],
        "summary": {
          "totalCows": 3,
          "totalMilk": 40.3,
          "dayWiseTotals": {
            "2026-10-26": {"morning": 13.8, "evening": 7.0, "total": 20.8},
            "2026-10-25": {"morning": 10.5, "evening": 9.0, "total": 19.5}
          }
        }
      }
    };

    test('Parses API response correctly matching backend specifications', () {
      final response = MilkMatrixResponseModel.fromJson(sampleApiResponse);
      expect(response.success, true);
      expect(response.message, 'Milk production matrix fetched successfully');

      final data = response.data;
      expect(data.startDate, '2026-10-20');
      expect(data.endDate, '2026-10-26');
      expect(data.totalDays, 7);
      expect(data.dates.length, 7);
      expect(data.dates.first, '2026-10-26');

      expect(data.rows.length, 3);
      final cow1 = data.rows[0];
      expect(cow1.cattleId, '001');
      expect(cow1.tagId, '01');
      expect(cow1.calfName, 'Gauri');
      expect(cow1.totalMilk, 13.8);

      final entry26 = cow1.getEntryForDate('2026-10-26');
      expect(entry26.morning, 4.8);
      expect(entry26.evening, 0.0);
      expect(entry26.total, 4.8);

      expect(data.summary.totalCows, 3);
      expect(data.summary.totalMilk, 40.3);
      expect(data.summary.getDayTotal('2026-10-26').total, 20.8);
    });

    test('Natural sorting correctly orders alphanumeric cattle IDs', () {
      final list = [
        const MilkMatrixRow(cattleId: '10', tagId: '04'),
        const MilkMatrixRow(cattleId: '001', tagId: '01'),
        const MilkMatrixRow(cattleId: '03', tagId: '05'),
        const MilkMatrixRow(cattleId: '05', tagId: '02'),
        const MilkMatrixRow(cattleId: '2', tagId: '03'),
      ];

      // Sort natural ascending
      list.sort((a, b) => naturalCompare(a.cattleId, b.cattleId));
      expect(list.map((r) => r.cattleId).toList(), ['001', '2', '03', '05', '10']);
    });

    test('Numeric sorting for tag ID handles numeric values naturally', () {
      final list = [
        const MilkMatrixRow(cattleId: '01', tagId: '15'),
        const MilkMatrixRow(cattleId: '02', tagId: '02'),
        const MilkMatrixRow(cattleId: '03', tagId: '01'),
        const MilkMatrixRow(cattleId: '04', tagId: '100'),
      ];

      list.sort((a, b) {
        final numA = int.tryParse(a.tagId) ?? 0;
        final numB = int.tryParse(b.tagId) ?? 0;
        return numA.compareTo(numB);
      });

      expect(list.map((r) => r.tagId).toList(), ['01', '02', '15', '100']);
    });

    test('Date shift values sort correctly', () {
      final response = MilkMatrixResponseModel.fromJson(sampleApiResponse);
      final rows = List<MilkMatrixRow>.from(response.data.rows);

      // Sort by 2026-10-26 morning descending
      rows.sort((a, b) {
        final mA = a.getEntryForDate('2026-10-26').morning;
        final mB = b.getEntryForDate('2026-10-26').morning;
        return mB.compareTo(mA);
      });

      expect(rows[0].cattleId, '03'); // 6.0 L
      expect(rows[1].cattleId, '001'); // 4.8 L
      expect(rows[2].cattleId, '05'); // 3.0 L
    });

    test('Search filter matches cattleId, tagId, and calfName', () {
      final response = MilkMatrixResponseModel.fromJson(sampleApiResponse);
      final rows = response.data.rows;

      // Filter by "Gauri"
      final gauri = rows.where((r) => r.matchesSearch('gauri')).toList();
      expect(gauri.length, 1);
      expect(gauri.first.cattleId, '001');

      // Filter by tag "15"
      final tag15 = rows.where((r) => r.matchesSearch('15')).toList();
      expect(tag15.length, 1);
      expect(tag15.first.cattleId, '03');

      // Filter by cattleId "05"
      final cow05 = rows.where((r) => r.matchesSearch('05')).toList();
      expect(cow05.length, 1);
      expect(cow05.first.calfName, 'Nandini');
    });

    test('Fallback summary computes accurate sums if backend summary omitted', () {
      final response = MilkMatrixResponseModel.fromJson(sampleApiResponse);
      final rows = response.data.rows;
      final dates = response.data.dates;

      final computedSummary = MilkMatrixSummary.computeFromRows(rows, dates);
      expect(computedSummary.totalCows, 3);
      expect(computedSummary.totalMilk, 40.3);

      final oct26 = computedSummary.getDayTotal('2026-10-26');
      expect(oct26.morning, 13.8);
      expect(oct26.evening, 7.0);
      expect(oct26.total, 20.8);
    });

    test('Date range validation constraints (Max 30 days & start <= end)', () {
      final start = DateTime(2026, 10, 1);
      final end = DateTime(2026, 10, 25);
      final daysDiff = end.difference(start).inDays + 1;
      expect(daysDiff <= 30, true);
      expect(daysDiff, 25);

      final invalidEnd = DateTime(2026, 11, 15);
      final invalidDiff = invalidEnd.difference(start).inDays + 1;
      expect(invalidDiff > 30, true);
      expect(invalidDiff, 46);

      final reverseStart = DateTime(2026, 10, 20);
      final reverseEnd = DateTime(2026, 10, 10);
      expect(reverseStart.isAfter(reverseEnd), true);
    });
  });

  group('Milk Production Matrix - Today vs Yesterday Variance Tests', () {
    test('Calculates and formats Before/After variance matching exact specifications', () {
      // User's exact example: 5.73 - 5.07 = + ( 0.66 )
      const row1 = MilkMatrixRow(
        cattleId: '001',
        tagId: '01',
        calfName: 'Gauri',
        entries: {
          '2026-10-26': MilkMatrixShiftEntry(morning: 3.73, evening: 2.00, total: 5.73),
          '2026-10-25': MilkMatrixShiftEntry(morning: 3.07, evening: 2.00, total: 5.07),
        },
      );

      final diff1 = row1.getDailyVariance('2026-10-26', '2026-10-25');
      expect((diff1 - 0.66).abs() < 0.001, true);
      expect(row1.formatDailyVariance('2026-10-26', '2026-10-25'), '+ ( 0.66 )');

      // Negative variance: e.g. 4.8 - 9.0 = - ( 4.20 )
      const row2 = MilkMatrixRow(
        cattleId: '03',
        tagId: '15',
        calfName: 'Kamdhenu',
        entries: {
          '2026-10-26': MilkMatrixShiftEntry(morning: 2.8, evening: 2.0, total: 4.8),
          '2026-10-25': MilkMatrixShiftEntry(morning: 5.0, evening: 4.0, total: 9.0),
        },
      );

      final diff2 = row2.getDailyVariance('2026-10-26', '2026-10-25');
      expect((diff2 - (-4.20)).abs() < 0.001, true);
      expect(row2.formatDailyVariance('2026-10-26', '2026-10-25'), '- ( 4.20 )');

      // Zero variance: e.g. 5.0 - 5.0 = 0.00
      const row3 = MilkMatrixRow(
        cattleId: '05',
        tagId: '02',
        calfName: 'Nandini',
        entries: {
          '2026-10-26': MilkMatrixShiftEntry(morning: 2.5, evening: 2.5, total: 5.0),
          '2026-10-25': MilkMatrixShiftEntry(morning: 2.5, evening: 2.5, total: 5.0),
        },
      );

      final diff3 = row3.getDailyVariance('2026-10-26', '2026-10-25');
      expect(diff3, 0.0);
      expect(row3.formatDailyVariance('2026-10-26', '2026-10-25'), '0.00');
    });

    test('Summary daily variance calculates difference across total yields', () {
      const summary = MilkMatrixSummary(
        totalCows: 3,
        totalMilk: 40.3,
        dayWiseTotals: {
          '2026-10-26': MilkMatrixShiftEntry(morning: 13.8, evening: 7.0, total: 20.8),
          '2026-10-25': MilkMatrixShiftEntry(morning: 10.5, evening: 9.0, total: 19.5),
        },
      );

      final summaryDiff = summary.getDailyVariance('2026-10-26', '2026-10-25');
      expect((summaryDiff - 1.30).abs() < 0.001, true);
      expect(summary.formatDailyVariance('2026-10-26', '2026-10-25'), '+ ( 1.30 )');
    });

    test('Sorting rows by daily variance orders accurately', () {
      const rowPositive = MilkMatrixRow(
        cattleId: '001',
        entries: {
          '2026-10-26': MilkMatrixShiftEntry(morning: 3.73, evening: 2.00, total: 5.73),
          '2026-10-25': MilkMatrixShiftEntry(morning: 3.07, evening: 2.00, total: 5.07),
        },
      ); // +0.66

      const rowNegative = MilkMatrixRow(
        cattleId: '03',
        entries: {
          '2026-10-26': MilkMatrixShiftEntry(morning: 2.8, evening: 2.0, total: 4.8),
          '2026-10-25': MilkMatrixShiftEntry(morning: 5.0, evening: 4.0, total: 9.0),
        },
      ); // -4.20

      const rowZero = MilkMatrixRow(
        cattleId: '05',
        entries: {
          '2026-10-26': MilkMatrixShiftEntry(morning: 2.5, evening: 2.5, total: 5.0),
          '2026-10-25': MilkMatrixShiftEntry(morning: 2.5, evening: 2.5, total: 5.0),
        },
      ); // 0.00

      final list = [rowPositive, rowNegative, rowZero];

      // Sort descending (highest gainers first)
      list.sort((a, b) {
        final diffA = a.getDailyVariance('2026-10-26', '2026-10-25');
        final diffB = b.getDailyVariance('2026-10-26', '2026-10-25');
        return diffB.compareTo(diffA);
      });

      expect(list.map((r) => r.cattleId).toList(), ['001', '05', '03']);

      // Sort ascending (biggest drops first)
      list.sort((a, b) {
        final diffA = a.getDailyVariance('2026-10-26', '2026-10-25');
        final diffB = b.getDailyVariance('2026-10-26', '2026-10-25');
        return diffA.compareTo(diffB);
      });

      expect(list.map((r) => r.cattleId).toList(), ['03', '05', '001']);
    });
  });

  group('Milk Production Matrix - Excel Exporter Tests', () {
    test('Generates production-grade multi-tier Excel spreadsheet', () {
      final Workbook workbook = Workbook();
      final Worksheet sheet = workbook.worksheets[0];
      sheet.name = 'Milk Summary';

      // Tier 1 headers
      final Range rCow = sheet.getRangeByIndex(1, 1, 2, 1);
      rCow.merge();
      rCow.setText('COW');
      rCow.cellStyle.bold = true;
      rCow.cellStyle.fontColor = '#FFFFFF';
      rCow.cellStyle.backColor = '#162514';

      final Range rTag = sheet.getRangeByIndex(1, 2, 2, 2);
      rTag.merge();
      rTag.setText('TAG');
      rTag.cellStyle.bold = true;
      rTag.cellStyle.fontColor = '#FFFFFF';
      rTag.cellStyle.backColor = '#162514';

      final Range rDate = sheet.getRangeByIndex(1, 4, 1, 6);
      rDate.merge();
      rDate.setText('26 Oct 2026');
      rDate.cellStyle.bold = true;
      rDate.cellStyle.fontColor = '#FFFFFF';
      rDate.cellStyle.backColor = '#243F21';

      // Tier 2 headers
      sheet.getRangeByIndex(2, 4).setText('MORNING');
      sheet.getRangeByIndex(2, 5).setText('EVENING');
      sheet.getRangeByIndex(2, 6).setText('TOTAL');

      // Data row
      sheet.getRangeByIndex(3, 1).setText('001');
      sheet.getRangeByIndex(3, 2).setText('01');
      sheet.getRangeByIndex(3, 4).setNumber(4.8);
      sheet.getRangeByIndex(3, 5).setNumber(0.0);
      sheet.getRangeByIndex(3, 6).setNumber(4.8);

      final List<int> bytes = workbook.saveAsStream();
      workbook.dispose();

      expect(bytes.isNotEmpty, true);
      expect(bytes.length > 2000, true);
    });
  });

  group('Custom Date Range Picker Dialog Widget Tests', () {
    testWidgets('Renders CustomDateRangePickerDialog with dual-month calendars and presets', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final start = DateTime(2026, 10, 1);
      final end = DateTime(2026, 10, 15);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomDateRangePickerDialog(
              initialStartDate: start,
              initialEndDate: end,
              maxDays: 30,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check header and preset labels
      expect(find.text('Select Date Range'), findsOneWidget);
      expect(find.text('QUICK PRESETS'), findsOneWidget);
      expect(find.text('Last 7 Days'), findsOneWidget);
      expect(find.text('Last 15 Days'), findsOneWidget);
      expect(find.text('Last 30 Days'), findsOneWidget);
      expect(find.text('Apply Date Range'), findsOneWidget);

      // Tap on Last 7 Days preset
      await tester.tap(find.text('Last 7 Days'));
      await tester.pumpAndSettle();

      expect(find.text('7 Days'), findsWidgets);
    });
  });

  group('Milk Matrix - Zero Scroll & View Mode Enhancements Tests', () {
    test('MilkSummaryController toggles matrixViewMode and KPI cards properly', () {
      final controller = MilkSummaryController(
        apiService: _FakeMilkApiService(),
        gaushalaService: _FakeGaushalaService(),
        storageService: _FakeStorageService(),
      );
      expect(controller.matrixViewMode.value, 'all_shifts');
      expect(controller.isDailyTotalOnly, false);
      expect(controller.showKpiCards.value, true);

      // Switch to daily totals only
      controller.setMatrixViewMode('total_only');
      expect(controller.matrixViewMode.value, 'total_only');
      expect(controller.isDailyTotalOnly, true);

      // Toggle matrix view mode back and forth
      controller.toggleMatrixViewMode();
      expect(controller.matrixViewMode.value, 'all_shifts');
      expect(controller.isDailyTotalOnly, false);

      // Toggle KPI cards
      controller.toggleKpiCards();
      expect(controller.showKpiCards.value, false);
      controller.toggleKpiCards();
      expect(controller.showKpiCards.value, true);
    });

    testWidgets('MilkMatrixTableWidget renders quick scroll navigation toolbar and daily total mode',
        (tester) async {
      final controller = MilkSummaryController(
        apiService: _FakeMilkApiService(),
        gaushalaService: _FakeGaushalaService(),
        storageService: _FakeStorageService(),
      );
      controller.rawMatrixData.value = MilkMatrixData(
        startDate: '2026-10-20',
        endDate: '2026-10-26',
        totalDays: 2,
        dates: ['2026-10-25', '2026-10-26'],
        columns: [],
        rows: [
          MilkMatrixRow(
            cowId: 'cow1',
            cattleId: '001',
            tagId: '10',
            calfName: 'Gauri',
            totalMilk: 15.0,
            entries: {
              '2026-10-25': const MilkMatrixShiftEntry(morning: 5.0, evening: 3.0, total: 8.0),
              '2026-10-26': const MilkMatrixShiftEntry(morning: 4.0, evening: 3.0, total: 7.0),
            },
          ),
        ],
        summary: MilkMatrixSummary(
          totalCows: 1,
          totalMilk: 15.0,
          dayWiseTotals: {
            '2026-10-25': const MilkMatrixShiftEntry(morning: 5.0, evening: 3.0, total: 8.0),
            '2026-10-26': const MilkMatrixShiftEntry(morning: 4.0, evening: 3.0, total: 7.0),
          },
        ),
      );
      controller.isLoading.value = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 600,
              width: 1000,
              child: MilkMatrixTableWidget(controller: controller),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check toolbar and SR NO column presence
      expect(find.text('Milk Ledger'), findsOneWidget);
      expect(find.text('SR NO'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Today ⏩'), findsOneWidget);
      expect(find.text('Scroll:'), findsOneWidget);

      // Switch to Daily Totals mode
      controller.setMatrixViewMode('total_only');
      await tester.pumpAndSettle();

      expect(find.text('Daily Totals'), findsOneWidget);
      expect(find.text('TOTAL (L)'), findsWidgets);
    });
  });
}
