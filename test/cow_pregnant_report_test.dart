import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:ayushka/app/data/models/cow_pregnant_report_model.dart';
import 'package:ayushka/app/data/models/gaushala_model.dart';
import 'package:ayushka/app/data/models/shed_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/permission_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/modules/cow_pregnant_report/cow_pregnant_report_controller.dart';
import 'package:ayushka/app/modules/cow_pregnant_report/cow_pregnant_report_pdf_exporter.dart';
import 'package:ayushka/app/modules/cow_pregnant_report/cow_pregnant_report_screen.dart';
import 'package:ayushka/app/modules/notification/notification_controller.dart';
import 'package:ayushka/models/permission_model.dart';

class _FakeApiService extends GetxService implements ApiService {
  final List<Map<String, dynamic>> capturedReportQueries = [];

  CowPregnantReportModel reportToReturn = CowPregnantReportModel.fromJson(
    _samplePayload,
  );

  @override
  Future<List<ShedModel>> getSheds({String? gaushalaId}) async {
    return const [
      ShedModel(id: 's1', shedName: 'Shed 1', shedNumber: '1'),
      ShedModel(id: 's2', shedName: 'Shed 2', shedNumber: '2'),
    ];
  }

  @override
  Future<CowPregnantReportModel> fetchCowPregnantReport({
    required String gaushalaId,
    String? isMilking,
    String? isPregnant,
    String? shedId,
    String? shedNumber,
    String? date,
  }) async {
    capturedReportQueries.add({
      'gaushalaId': gaushalaId,
      'isMilking': isMilking ?? 'all',
      'isPregnant': isPregnant ?? 'all',
      'shedNumber': ?shedNumber,
      'date': ?date,
    });
    return reportToReturn;
  }

  @override
  Future<ExcelExportResult> exportCowPregnantReportExcel({
    required String gaushalaId,
    String? isMilking,
    String? isPregnant,
    String? shedId,
    String? shedNumber,
    String? date,
    ProgressCallback? onReceiveProgress,
  }) async {
    return ExcelExportResult(
      bytes: const [1, 2, 3],
      fileName: 'Pregnant_Cattle_List_${date ?? '2026-12-17'}.xlsx',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGaushalaService extends GetxService
    implements GaushalaSessionService {
  @override
  final Rxn<GaushalaModel> selectedGaushala = Rxn<GaushalaModel>();
  @override
  final RxList<GaushalaModel> gaushalas = <GaushalaModel>[].obs;
  @override
  final RxBool isLoading = false.obs;
  @override
  bool get canChangeGaushala => false;
  @override
  String get selectedGaushalaId => 'g1';
  @override
  String get selectedGaushalaName => 'ayushka_navsari';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStorageService extends GetxService implements StorageService {
  @override
  UserModel? getUser() => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePermissionService extends GetxService implements PermissionService {
  @override
  final RxList<PermissionItemModel> rxPermissions = <PermissionItemModel>[].obs;
  @override
  final RxInt rxVersion = 0.obs;
  @override
  final RxBool rxIsLoading = false.obs;
  @override
  final RxBool rxIsAdmin = true.obs;
  final RxBool rxIsSuperAdmin = true.obs;
  @override
  bool get isSuperAdmin => true;
  @override
  bool get isAdmin => true;
  bool isModuleEnabled(String moduleKey) => true;
  @override
  bool hasPermission({
    required String module,
    required String subModule,
    PermissionAction action = PermissionAction.view,
  }) =>
      true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotificationController extends GetxController
    implements NotificationController {
  @override
  final RxInt unreadCount = 0.obs;
  @override
  int get totalUnreadCount => unreadCount.value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const Map<String, dynamic> _samplePayload = {
  'gaushalaId': 'g1',
  'gaushalaName': 'ayushka_navsari',
  'date': '2026-12-17',
  'displayDate': '17-12-2026',
  'filters': {
    'isMilking': 'true',
    'isPregnant': 'true',
    'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
  },
  'totalCows': 2,
  'sheds': [
    {
      'shedId': 's1',
      'shedName': 'Shed 1',
      'shedNumber': '1',
      'totalCows': 2,
      'rows': [
        {
          'slNo': 1,
          'cowId': 'c1',
          'tag_id': '2',
          'cattleId': '2',
          'calf_name': 'Gauri',
          'type': {'_id': 't1', 'typeName': 'milking & pregnent'},
          'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
          'breedingStatus': 'PREGNANT',
          'pregDate': '2026-02-14',
          'pregTime': '00-10-03',
        },
        {
          'slNo': 2,
          'cowId': 'c2',
          'tag_id': '14',
          'cattleId': '14',
          'calf_name': 'Nandini',
          'type': {'_id': 't3', 'typeName': 'dry & pregnent'},
          'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
          'breedingStatus': 'PREGNANT',
          'pregDate': '2026-03-01',
          'pregTime': '',
        },
      ],
    },
  ],
  'rows': [
    {
      'slNo': 1,
      'cowId': 'c1',
      'tag_id': '2',
      'cattleId': '2',
      'type': {'_id': 't1', 'typeName': 'milking & pregnent'},
      'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
      'breedingStatus': 'PREGNANT',
      'pregDate': '2026-02-14',
      'pregTime': '00-10-03',
    },
    {
      'slNo': 2,
      'cowId': 'c2',
      'tag_id': '14',
      'cattleId': '14',
      'type': {'_id': 't3', 'typeName': 'dry & pregnent'},
      'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
      'breedingStatus': 'PREGNANT',
      'pregDate': '2026-03-01',
      'pregTime': '',
    },
  ],
};

void main() {
  tearDown(() {
    Get.reset();
  });

  group('Cattle Type & Pregnant Report Tests', () {
    test('CowPregnantReportModel parses sheds, rows, filters, and fallback dash',
        () {
      final model = CowPregnantReportModel.fromJson(_samplePayload);
      expect(model.gaushalaName, 'ayushka_navsari');
      expect(model.displayDate, '17-12-2026');
      expect(model.filters?.isMilking, 'true');
      expect(model.filters?.isPregnant, 'true');
      expect(model.totalCows, 2);
      expect(model.sheds.length, 1);
      expect(model.sheds.first.displayTitle, 'Shed 1');
      expect(model.sheds.first.rows.length, 2);
      expect(model.sheds.first.rows[0].displayCattleId, '2');
      expect(model.sheds.first.rows[0].displayPregTime, '00-10-03');
      expect(model.sheds.first.rows[0].displayTypeName, 'milking & pregnent');
      expect(model.sheds.first.rows[1].displayPregTime, '-');
    });

    test(
        'Controller loads sheds and auto-reloads on milking/pregnant filter changes',
        () async {
      final api = _FakeApiService();
      final controller = CowPregnantReportController(
        apiService: api,
        gaushalaService: _FakeGaushalaService(),
        storageService: _FakeStorageService(),
      );

      await controller.loadFiltersAndReport();
      expect(controller.availableSheds.length, 2);
      expect(controller.reportData.value?.totalCows, 2);
      expect(api.capturedReportQueries.last['isMilking'], 'all');
      expect(api.capturedReportQueries.last['isPregnant'], 'all');

      controller.setIsMilking('true');
      await Future<void>.delayed(Duration.zero);
      expect(api.capturedReportQueries.last['isMilking'], 'true');
      expect(api.capturedReportQueries.last['isPregnant'], 'all');

      controller.setIsPregnant('false');
      await Future<void>.delayed(Duration.zero);
      expect(api.capturedReportQueries.last['isMilking'], 'true');
      expect(api.capturedReportQueries.last['isPregnant'], 'false');

      controller.setShedNumber('1');
      await Future<void>.delayed(Duration.zero);
      expect(api.capturedReportQueries.last['shedNumber'], '1');

      controller.setDate(DateTime(2026, 12, 10));
      await Future<void>.delayed(Duration.zero);
      expect(api.capturedReportQueries.last['date'], '2026-12-10');

      controller.clearFilters();
      await Future<void>.delayed(Duration.zero);
      expect(controller.selectedIsMilking.value, 'all');
      expect(controller.selectedIsPregnant.value, 'all');
      expect(api.capturedReportQueries.last['isMilking'], 'all');
      expect(api.capturedReportQueries.last['isPregnant'], 'all');
    });

    testWidgets(
        'Screen renders shed-wise table, combined 2-column view, and empty state',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final api = _FakeApiService();
      Get.put<ApiService>(api);
      Get.put<GaushalaSessionService>(_FakeGaushalaService());
      Get.put<StorageService>(_FakeStorageService());
      Get.put<PermissionService>(_FakePermissionService());
      Get.put<NotificationController>(_FakeNotificationController());
      final controller = Get.put<CowPregnantReportController>(
        CowPregnantReportController(
          apiService: api,
          gaushalaService: _FakeGaushalaService(),
          storageService: _FakeStorageService(),
        ),
      );
      await controller.loadFiltersAndReport();

      await tester.pumpWidget(
        const MaterialApp(
          home: CowPregnantReportScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pregnant / Cattle Type Report'), findsWidgets);
      expect(find.text('Total: 2 Cows'), findsOneWidget);
      expect(find.text('Milking Status:'), findsOneWidget);
      expect(find.text('Pregnant Status:'), findsOneWidget);
      expect(find.text('Milking'), findsOneWidget);
      expect(find.text('Non-Milking'), findsOneWidget);
      expect(find.text('Pregnant'), findsOneWidget);
      expect(find.text('Non-Pregnant'), findsOneWidget);
      expect(find.text('All Sheds'), findsOneWidget);
      expect(find.text('Download PDF'), findsOneWidget);
      expect(find.text('Export Excel'), findsNothing);
      expect(find.text('SL. No.'), findsOneWidget);
      expect(find.text("Cattle I'D"), findsOneWidget);
      expect(find.text('PREG. Time'), findsOneWidget);
      expect(find.text('00-10-03'), findsOneWidget);

      // Switch to Combined 2-column register view
      await tester.tap(find.text('Combined'));
      await tester.pumpAndSettle();
      expect(find.text('Register (1 – 1)'), findsOneWidget);
      expect(find.text('Register (2 – 2)'), findsOneWidget);

      // Empty state
      api.reportToReturn = const CowPregnantReportModel(
        displayDate: '17-12-2026',
        totalCows: 0,
        sheds: [],
        rows: [],
      );
      await controller.fetchReport();
      await tester.pumpAndSettle();
      expect(find.text('No cattle found for selected type/shed'), findsOneWidget);
    });

    test(
        'Generates A4 Portrait PDF with 70 records per page (35 left + 35 right) and paginates > 70',
        () async {
      final smallReport = CowPregnantReportModel.fromJson(_samplePayload);
      final smallBytes = await CowPregnantReportPdfExporter.generatePdfBytes(
        report: smallReport,
        selectedIsMilking: 'true',
        selectedIsPregnant: 'true',
      );
      expect(latin1.decode(smallBytes.sublist(0, 5)), '%PDF-');
      expect(_extractPdfPageCount(smallBytes), 1);
      expect(_hasA4PortraitMediaBox(smallBytes), true);

      Future<int> pageCountFor(int count) async {
        final rows = List<CowPregnantReportRow>.generate(
          count,
          (i) => CowPregnantReportRow(
            slNo: i + 1,
            cattleId: '${10 + i}',
            pregTime: '00-07-${(10 + (i % 18)).toString().padLeft(2, '0')}',
          ),
        );
        final report = CowPregnantReportModel(
          gaushalaName: 'Gaushala 1',
          date: '2026-12-17',
          displayDate: '17-12-2026',
          totalCows: count,
          sheds: [
            ShedReportGroup(
              shedName: 'Gaushala 1',
              shedNumber: 'A',
              totalCows: count,
              rows: rows,
            ),
          ],
          rows: rows,
        );
        final bytes = await CowPregnantReportPdfExporter.generatePdfBytes(
          report: report,
          selectedIsMilking: 'true',
          selectedIsPregnant: 'true',
        );
        expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
        expect(_hasA4PortraitMediaBox(bytes), true);
        return _extractPdfPageCount(bytes);
      }

      expect(await pageCountFor(35), 1);
      expect(await pageCountFor(70), 1);
      expect(await pageCountFor(71), 2);
      expect(await pageCountFor(140), 2);
      expect(await pageCountFor(152), 3);
      expect(
        CowPregnantReportPdfExporter.formatDownloadDate(DateTime(2026, 12, 17)),
        'Date: 17-12-2026',
      );
    });

    test(
        'Omits right table until left table is full and draws right table borders only for actual rows',
        () async {
      Future<Uint8List> buildPdfForCount(int count) {
        final rows = List<CowPregnantReportRow>.generate(
          count,
          (i) => CowPregnantReportRow(
            slNo: i + 1,
            cattleId: '${10 + i}',
            pregTime: '00-07-${(10 + (i % 18)).toString().padLeft(2, '0')}',
          ),
        );
        final report = CowPregnantReportModel(
          gaushalaName: 'Gaushala 2',
          date: '2026-12-22',
          displayDate: '22-12-2026',
          totalCows: count,
          sheds: [
            ShedReportGroup(
              shedName: 'Gaushala 2',
              shedNumber: '2',
              totalCows: count,
              rows: rows,
            ),
          ],
          rows: rows,
        );
        return CowPregnantReportPdfExporter.generatePdfBytes(
          report: report,
          selectedIsMilking: 'all',
          selectedIsPregnant: 'true',
        );
      }

      final String stream1 = _extractPdfStreamText(await buildPdfForCount(1));
      final String stream35 = _extractPdfStreamText(await buildPdfForCount(35));
      final String stream36 = _extractPdfStreamText(await buildPdfForCount(36));
      final String stream70 = _extractPdfStreamText(await buildPdfForCount(70));

      expect(RegExp(r'PREG\.').allMatches(stream1).length, 1);
      expect(RegExp(r'PREG\.').allMatches(stream35).length, 1);
      expect(RegExp(r'PREG\.').allMatches(stream36).length, 2);
      expect(RegExp(r'PREG\.').allMatches(stream70).length, 2);

      final int lines35 = RegExp(r'\bl\b').allMatches(stream35).length;
      final int lines36 = RegExp(r'\bl\b').allMatches(stream36).length;
      final int lines70 = RegExp(r'\bl\b').allMatches(stream70).length;

      expect(lines36, greaterThan(lines35));
      expect(lines36, lessThan(lines70));
    });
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

String _extractPdfStreamText(Uint8List pdfBytes) {
  final String raw = latin1.decode(pdfBytes);
  final StringBuffer buffer = StringBuffer();
  for (final RegExpMatch match
      in RegExp(r'stream\r?\n([\s\S]*?)\r?\nendstream').allMatches(raw)) {
    final List<int> encoded = latin1.encode(match.group(1)!);
    try {
      buffer.writeln(latin1.decode(zlib.decode(encoded)));
    } catch (_) {
      buffer.writeln(match.group(1)!);
    }
  }
  return buffer.toString();
}
