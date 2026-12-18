import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:ayushka/app/data/models/shed_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/modules/milk/controllers/milk_summary_controller.dart';
import 'package:ayushka/modules/milk/models/milk_matrix_model.dart';
import 'package:ayushka/modules/milk/services/milk_api_service.dart';
import 'package:ayushka/modules/milk/utils/milk_matrix_pdf_exporter.dart';
import 'package:ayushka/modules/milk/views/widgets/milk_date_range_selector_widget.dart';

class _FakeMilkApiService extends GetxService implements MilkApiService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGaushalaService extends GetxService
    implements GaushalaSessionService {
  @override
  String get selectedGaushalaId => 'g1';
  @override
  String get selectedGaushalaName => 'Gaushala 1';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStorageService extends GetxService implements StorageService {
  @override
  UserModel? getUser() => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<MilkMatrixRow> _generateSampleRows(int count,
    {String date = '2026-12-15'}) {
  return List<MilkMatrixRow>.generate(count, (index) {
    final int tagNum = index + 1;
    final double morning = ((index * 7 + 3) % 50) / 10.0 + 0.5;
    final double evening = ((index * 5 + 2) % 45) / 10.0 + 0.3;
    final double total = morning + evening;
    return MilkMatrixRow(
      cowId: 'cow_$tagNum',
      cattleId: tagNum.toString().padLeft(3, '0'),
      tagId: tagNum.toString(),
      calfName: 'Cow_$tagNum',
      totalMilk: total,
      entries: <String, MilkMatrixShiftEntry>{
        date: MilkMatrixShiftEntry(
          morning: morning,
          evening: evening,
          total: total,
        ),
      },
    );
  });
}

int _extractPdfPageCount(Uint8List pdfBytes) {
  final String raw = latin1.decode(pdfBytes);
  final RegExpMatch? match =
      RegExp(r'/Type\s*/Pages\b[^>]*/Count\s+(\d+)').firstMatch(raw);
  if (match != null) {
    return int.parse(match.group(1)!);
  }
  return RegExp(r'/Type\s*/Page\b').allMatches(raw).length;
}

bool _hasA4PortraitMediaBox(Uint8List pdfBytes) {
  final String raw = latin1.decode(pdfBytes);
  final RegExpMatch? match = RegExp(
    r'/MediaBox\s*\[\s*0(?:\.0+)?\s+0(?:\.0+)?\s+([\d.]+)\s+([\d.]+)\s*\]',
  ).firstMatch(raw);
  if (match == null) return false;
  final double? w = double.tryParse(match.group(1)!);
  final double? h = double.tryParse(match.group(2)!);
  if (w == null || h == null) return false;
  return (w - 595.28).abs() < 1.0 && (h - 841.89).abs() < 1.0 && h > w;
}

void main() {
  group('MilkMatrixPdfExporter - Shift Selection, Sorting & A4 PDF Tests', () {
    test(
        'Case 1 (Morning ON + Evening ON): sorts by Morning Milk descending, NOT combined total',
        () async {
      // Cow A: Morning 7.0 + Evening 1.0 = 8.0 total
      // Cow B: Morning 5.0 + Evening 9.0 = 14.0 total (higher combined, lower morning)
      // Cow C: Morning 3.0 + Evening 2.0 = 5.0 total
      final rows = <MilkMatrixRow>[
        const MilkMatrixRow(
          cattleId: '002',
          tagId: 'B',
          totalMilk: 14.0,
          entries: {
            '2026-12-15':
                MilkMatrixShiftEntry(morning: 5.0, evening: 9.0, total: 14.0),
          },
        ),
        const MilkMatrixRow(
          cattleId: '003',
          tagId: 'C',
          totalMilk: 5.0,
          entries: {
            '2026-12-15':
                MilkMatrixShiftEntry(morning: 3.0, evening: 2.0, total: 5.0),
          },
        ),
        const MilkMatrixRow(
          cattleId: '001',
          tagId: 'A',
          totalMilk: 8.0,
          entries: {
            '2026-12-15':
                MilkMatrixShiftEntry(morning: 7.0, evening: 1.0, total: 8.0),
          },
        ),
      ];
      final originalOrder = rows.map((r) => r.tagId).toList();

      final records = MilkMatrixPdfExporter.prepareReportRecords(
        rows: rows,
        dates: const ['2026-12-15'],
        includeMorning: true,
        includeEvening: true,
      );

      // Original list must not be mutated
      expect(rows.map((r) => r.tagId).toList(), originalOrder);
      // Sorted by Morning descending: A (7.0) -> B (5.0) -> C (3.0)
      expect(records.map((r) => r.tagNumber).toList(), ['A', 'B', 'C']);
      expect(records[0].morning, 7.0);
      expect(records[0].evening, 1.0);
      expect(records[1].morning, 5.0);
      expect(records[1].evening, 9.0);

      final bytes = await MilkMatrixPdfExporter.generatePdfBytes(
        rows: rows,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
        includeMorning: true,
        includeEvening: true,
      );
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
      expect(_extractPdfPageCount(bytes), 1);
      expect(_hasA4PortraitMediaBox(bytes), true);
    });

    test(
        'Case 2 (Morning ON + Evening OFF): sorts by Morning descending and excludes Evening',
        () async {
      final rows = <MilkMatrixRow>[
        const MilkMatrixRow(
          cattleId: '001',
          tagId: '101',
          entries: {
            '2026-12-14':
                MilkMatrixShiftEntry(morning: 3.0, evening: 8.0, total: 11.0),
            '2026-12-15':
                MilkMatrixShiftEntry(morning: 4.0, evening: 7.0, total: 11.0),
          },
        ),
        const MilkMatrixRow(
          cattleId: '002',
          tagId: '102',
          entries: {
            '2026-12-14':
                MilkMatrixShiftEntry(morning: 5.0, evening: 1.0, total: 6.0),
            '2026-12-15':
                MilkMatrixShiftEntry(morning: 4.5, evening: 1.0, total: 5.5),
          },
        ),
      ];

      final records = MilkMatrixPdfExporter.prepareReportRecords(
        rows: rows,
        dates: const ['2026-12-14', '2026-12-15'],
        includeMorning: true,
        includeEvening: false,
      );

      // 102 has 9.5 morning > 101's 7.0 morning; evening is excluded (0.0)
      expect(records.map((r) => r.tagNumber).toList(), ['102', '101']);
      expect(records[0].morning, 9.5);
      expect(records[0].evening, 0.0);
      expect(records[1].morning, 7.0);
      expect(records[1].evening, 0.0);

      final bytes = await MilkMatrixPdfExporter.generatePdfBytes(
        rows: rows,
        dates: const ['2026-12-14', '2026-12-15'],
        startDate: '2026-12-14',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
        includeMorning: true,
        includeEvening: false,
      );
      expect(_extractPdfPageCount(bytes), 1);
      expect(_hasA4PortraitMediaBox(bytes), true);
    });

    test(
        'Case 3 (Morning OFF + Evening ON): sorts by Evening descending and excludes Morning',
        () async {
      final rows = <MilkMatrixRow>[
        const MilkMatrixRow(
          cattleId: '001',
          tagId: '101',
          entries: {
            '2026-12-15':
                MilkMatrixShiftEntry(morning: 8.0, evening: 2.0, total: 10.0),
          },
        ),
        const MilkMatrixRow(
          cattleId: '002',
          tagId: '102',
          entries: {
            '2026-12-15':
                MilkMatrixShiftEntry(morning: 1.0, evening: 6.5, total: 7.5),
          },
        ),
      ];

      final records = MilkMatrixPdfExporter.prepareReportRecords(
        rows: rows,
        dates: const ['2026-12-15'],
        includeMorning: false,
        includeEvening: true,
      );

      expect(records.map((r) => r.tagNumber).toList(), ['102', '101']);
      expect(records[0].morning, 0.0);
      expect(records[0].evening, 6.5);
      expect(records[1].morning, 0.0);
      expect(records[1].evening, 2.0);

      final bytes = await MilkMatrixPdfExporter.generatePdfBytes(
        rows: rows,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
        includeMorning: false,
        includeEvening: true,
      );
      expect(_extractPdfPageCount(bytes), 1);
      expect(_hasA4PortraitMediaBox(bytes), true);
    });

    test('Throws ArgumentError when both Morning and Evening are OFF', () async {
      expect(
        () => MilkMatrixPdfExporter.generatePdfBytes(
          rows: _generateSampleRows(5),
          dates: const ['2026-12-15'],
          startDate: '2026-12-15',
          endDate: '2026-12-15',
          includeMorning: false,
          includeEvening: false,
        ),
        throwsArgumentError,
      );
    });

    test('Fits 70 records per A4 Portrait page across all shift combinations',
        () async {
      final rows70 = _generateSampleRows(70);
      final rows152 = _generateSampleRows(152);

      for (final combo in [
        (true, false),
        (false, true),
        (true, true),
      ]) {
        final bytes70 = await MilkMatrixPdfExporter.generatePdfBytes(
          rows: rows70,
          dates: const ['2026-12-15'],
          startDate: '2026-12-15',
          endDate: '2026-12-15',
          gaushalaName: 'Gaushala 1',
          includeMorning: combo.$1,
          includeEvening: combo.$2,
        );
        expect(_extractPdfPageCount(bytes70), 1,
            reason: 'Expected 1 page for 70 records with shifts $combo');
        expect(_hasA4PortraitMediaBox(bytes70), true);

        final bytes152 = await MilkMatrixPdfExporter.generatePdfBytes(
          rows: rows152,
          dates: const ['2026-12-15'],
          startDate: '2026-12-15',
          endDate: '2026-12-15',
          gaushalaName: 'Gaushala 1',
          includeMorning: combo.$1,
          includeEvening: combo.$2,
        );
        expect(_extractPdfPageCount(bytes152), 3,
            reason: 'Expected 3 pages for 152 records with shifts $combo');
        expect(_hasA4PortraitMediaBox(bytes152), true);
      }
    });

    testWidgets(
        'Controller defaults Morning ON / Evening OFF and widget toggles both next to Download PDF',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final controller = MilkSummaryController(
        apiService: _FakeMilkApiService(),
        gaushalaService: _FakeGaushalaService(),
        storageService: _FakeStorageService(),
      );

      // Morning must be ON and Evening OFF by default
      expect(controller.exportIncludeMorning.value, true);
      expect(controller.exportIncludeEvening.value, false);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MilkDateRangeSelectorWidget(controller: controller),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Morning'), findsOneWidget);
      expect(find.text('Evening'), findsOneWidget);
      expect(find.text('Download PDF'), findsOneWidget);

      // Toggle Evening ON -> both ON
      await tester.tap(find.text('Evening'));
      await tester.pumpAndSettle();
      expect(controller.exportIncludeMorning.value, true);
      expect(controller.exportIncludeEvening.value, true);

      // Toggle Morning OFF -> only Evening ON
      await tester.tap(find.text('Morning'));
      await tester.pumpAndSettle();
      expect(controller.exportIncludeMorning.value, false);
      expect(controller.exportIncludeEvening.value, true);
    });

    test('Displays "Gaushala <Shed Name>" in PDF title instead of Gaushala name',
        () async {
      expect(
        MilkMatrixPdfExporter.resolveReportTitle(
          gaushalaName: 'ayushka_navsari',
          shedNumber: 'S-01',
          shedName: 'Shed 1',
        ),
        'Gaushala Shed 1',
      );
      expect(
        MilkMatrixPdfExporter.resolveReportTitle(
          gaushalaName: 'ayushka_navsari',
          shedNumber: 'S-02',
          shedName: 'East Shed',
        ),
        'Gaushala East Shed',
      );
      expect(
        MilkMatrixPdfExporter.resolveReportTitle(
          gaushalaName: 'ayushka_navsari',
          shedNumber: 'S-03',
          shedName: '',
        ),
        'Gaushala S-03',
      );
      expect(
        MilkMatrixPdfExporter.resolveReportTitle(
          gaushalaName: 'Gaushala 1',
        ),
        'Gaushala 1',
      );

      final controller = MilkSummaryController(
        apiService: _FakeMilkApiService(),
        gaushalaService: _FakeGaushalaService(),
        storageService: _FakeStorageService(),
      );
      controller.availableSheds.assignAll([
        const ShedModel(id: 's1', shedName: 'Main Shed', shedNumber: 'S-01'),
        const ShedModel(id: 's2', shedName: 'East Shed', shedNumber: 'S-02'),
      ]);

      expect(controller.selectedShedName, isNull);
      controller.selectedShedNumber.value = 'S-01';
      expect(controller.selectedShedName, 'Main Shed');
      controller.selectedShedNumber.value = 'S-02';
      expect(controller.selectedShedName, 'East Shed');

      final bytes = await MilkMatrixPdfExporter.generatePdfBytes(
        rows: _generateSampleRows(10),
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
        shedNumber: 'S-02',
        shedName: 'East Shed',
        includeMorning: true,
        includeEvening: true,
      );
      expect(_extractPdfPageCount(bytes), 1);
      expect(_hasA4PortraitMediaBox(bytes), true);
    });
  });
}
