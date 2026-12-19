import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:intl/intl.dart';

import 'package:ayushka/app/data/models/shed_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/modules/milk/controllers/milk_summary_controller.dart';
import 'package:ayushka/modules/milk/models/milk_matrix_model.dart';
import 'package:ayushka/modules/milk/services/milk_api_service.dart';
import 'package:ayushka/modules/milk/views/widgets/milk_date_range_selector_widget.dart';
import 'package:ayushka/modules/milk/views/widgets/milk_matrix_table_widget.dart';

class _RecordingApiService extends GetxService implements ApiService {
  String? lastPath;
  Map<String, dynamic>? lastQuery;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    lastPath = path;
    lastQuery = queryParameters;
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{
        'success': true,
        'data': <String, dynamic>{
          'startDate': '2026-12-11',
          'endDate': '2026-12-17',
          'totalDays': 7,
          'dates': <String>['2026-12-17'],
          'columns': <dynamic>[],
          'rows': <dynamic>[],
          'summary': <String, dynamic>{'totalCows': 0, 'totalMilk': 0},
        },
      } as T,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMilkApiService extends GetxService implements MilkApiService {
  final List<String?> capturedShedNumbers = <String?>[];
  final List<(String, String)> capturedDateRanges = <(String, String)>[];
  final List<ShedModel> shedsToReturn = <ShedModel>[
    const ShedModel(id: 's2', shedName: 'East Shed', shedNumber: 'S-02'),
    const ShedModel(id: 's1', shedName: 'Main Shed', shedNumber: 'S-01'),
  ];
  MilkMatrixData dataToReturn = const MilkMatrixData(
    startDate: '2026-12-11',
    endDate: '2026-12-17',
    totalDays: 1,
    dates: ['2026-12-17'],
    rows: [
      MilkMatrixRow(
        cowId: 'c1',
        cattleId: '001',
        tagId: '01',
        calfName: 'Gauri',
        totalMilk: 10.0,
        entries: {
          '2026-12-17':
              MilkMatrixShiftEntry(morning: 5.0, evening: 5.0, total: 10.0),
        },
      ),
    ],
    summary: MilkMatrixSummary(totalCows: 1, totalMilk: 10.0),
  );

  @override
  Future<List<ShedModel>> getSheds({String? gaushalaId}) async {
    return shedsToReturn;
  }

  @override
  Future<MilkMatrixData> getMilkMatrix({
    required String startDate,
    required String endDate,
    String? gaushalaId,
    bool includeAllCows = true,
    String? shedNumber,
  }) async {
    capturedShedNumbers.add(shedNumber);
    capturedDateRanges.add((startDate, endDate));
    return dataToReturn;
  }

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

void main() {
  tearDown(() {
    Get.reset();
  });

  group('Milk Matrix Shed Number Filter Tests', () {
    test(
        'MilkApiService.getMilkMatrix includes shedNumber only when non-empty',
        () async {
      final recordingApi = _RecordingApiService();
      Get.put<ApiService>(recordingApi);
      final milkApi = MilkApiService();

      await milkApi.getMilkMatrix(
        startDate: '2026-12-11',
        endDate: '2026-12-17',
        gaushalaId: 'g1',
        shedNumber: null,
      );
      expect(recordingApi.lastPath, '/milk/matrix');
      expect(recordingApi.lastQuery!.containsKey('shedNumber'), false);

      await milkApi.getMilkMatrix(
        startDate: '2026-12-11',
        endDate: '2026-12-17',
        gaushalaId: 'g1',
        shedNumber: '   ',
      );
      expect(recordingApi.lastQuery!.containsKey('shedNumber'), false);

      await milkApi.getMilkMatrix(
        startDate: '2026-12-11',
        endDate: '2026-12-17',
        gaushalaId: 'g1',
        shedNumber: ' S-01 ',
      );
      expect(recordingApi.lastQuery!['shedNumber'], 'S-01');
    });

    test(
        'MilkSummaryController defaults to All Sheds, fetches sheds, and reloads on shed change/clear',
        () async {
      final fakeApi = _FakeMilkApiService();
      final controller = MilkSummaryController(
        apiService: fakeApi,
        gaushalaService: _FakeGaushalaService(),
        storageService: _FakeStorageService(),
      );

      expect(controller.selectedShedNumber.value, isNull);

      await controller.fetchSheds();
      expect(controller.availableSheds.map((s) => s.shedNumber).toList(),
          ['S-01', 'S-02']);

      controller.setShedNumber('S-01');
      await Future<void>.delayed(Duration.zero);
      expect(controller.selectedShedNumber.value, 'S-01');
      expect(fakeApi.capturedShedNumbers.last, 'S-01');

      controller.clearShedFilter();
      await Future<void>.delayed(Duration.zero);
      expect(controller.selectedShedNumber.value, isNull);
      expect(fakeApi.capturedShedNumbers.last, isNull);
    });

    testWidgets(
        'UI renders All Sheds dropdown, selects shed, clears back to All Sheds, and preserves empty state',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeApi = _FakeMilkApiService();
      final controller = MilkSummaryController(
        apiService: fakeApi,
        gaushalaService: _FakeGaushalaService(),
        storageService: _FakeStorageService(),
      );
      await controller.fetchSheds();
      await controller.fetchMatrixData();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                MilkDateRangeSelectorWidget(controller: controller),
                Expanded(child: MilkMatrixTableWidget(controller: controller)),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default is All Sheds
      expect(find.text('All Sheds'), findsOneWidget);

      // Select S-01 - Main Shed
      await tester.tap(find.text('All Sheds'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('S-01 - Main Shed').last);
      await tester.pumpAndSettle();

      expect(controller.selectedShedNumber.value, 'S-01');
      expect(fakeApi.capturedShedNumbers.last, 'S-01');

      // Simulate empty shed response -> empty state intact
      fakeApi.dataToReturn = const MilkMatrixData(
        startDate: '2026-12-11',
        endDate: '2026-12-17',
        totalDays: 1,
        dates: ['2026-12-17'],
        rows: [],
        summary: MilkMatrixSummary(totalCows: 0, totalMilk: 0),
      );
      await controller.fetchMatrixData();
      await tester.pumpAndSettle();
      expect(find.text('No Milk Production Records Found'), findsOneWidget);

      // Clear shed filter via close icon -> resets to All Sheds (null)
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(controller.selectedShedNumber.value, isNull);
      expect(fakeApi.capturedShedNumbers.last, isNull);
      expect(find.text('All Sheds'), findsOneWidget);
    });

    testWidgets(
        'Today and Yesterday buttons dynamically pass today/yesterday dates to API',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeApi = _FakeMilkApiService();
      final controller = MilkSummaryController(
        apiService: fakeApi,
        gaushalaService: _FakeGaushalaService(),
        storageService: _FakeStorageService(),
      );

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

      // Default preset is Today
      expect(controller.selectedPreset.value, 'today');
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final todayStr = DateFormat('yyyy-MM-dd').format(today);
      final yesterdayStr = DateFormat('yyyy-MM-dd').format(yesterday);

      // Tap Today
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(controller.selectedPreset.value, 'today');
      expect(controller.startDateFormatted, todayStr);
      expect(controller.endDateFormatted, todayStr);
      expect(fakeApi.capturedDateRanges.last, (todayStr, todayStr));

      // Tap Yesterday
      await tester.tap(find.text('Yesterday'));
      await tester.pumpAndSettle();
      expect(controller.selectedPreset.value, 'yesterday');
      expect(controller.startDateFormatted, yesterdayStr);
      expect(controller.endDateFormatted, yesterdayStr);
      expect(fakeApi.capturedDateRanges.last, (yesterdayStr, yesterdayStr));
    });

    testWidgets(
        'Shed dropdown caps popup height (menuMaxHeight) and scrolls smoothly with many sheds',
        (tester) async {
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeApi = _FakeMilkApiService();
      fakeApi.shedsToReturn
        ..clear()
        ..addAll(List<ShedModel>.generate(
          20,
          (i) => ShedModel(
            id: 's${i + 1}',
            shedName: 'Shed ${i + 1}',
            shedNumber: 'S-${(i + 1).toString().padLeft(2, '0')}',
          ),
        ));

      final controller = MilkSummaryController(
        apiService: fakeApi,
        gaushalaService: _FakeGaushalaService(),
        storageService: _FakeStorageService(),
      );
      await controller.fetchSheds();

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

      final dropdown = tester.widget<DropdownButton<String?>>(
          find.byType(DropdownButton<String?>));
      expect(dropdown.menuMaxHeight, 280);

      await tester.tap(find.text('All Sheds'));
      await tester.pumpAndSettle();

      // Popup menu should be bounded well below full screen height (1024px)
      final menuScrollView = find.byType(Scrollable).last;
      final menuBox = tester.getRect(menuScrollView);
      expect(menuBox.height <= 300, true);

      // Scroll down inside the dropdown popup and tap Shed 12
      await tester.drag(menuScrollView, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
        of: menuScrollView,
        matching: find.text('S-12 - Shed 12'),
      ));
      await tester.pumpAndSettle();

      expect(controller.selectedShedNumber.value, 'S-12');
      expect(controller.selectedShedName, 'Shed 12');
    });
  });
}
