import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:ayushka/app/data/models/cow_pregnant_report_model.dart';
import 'package:ayushka/app/data/models/cow_reproduction_report_models.dart';
import 'package:ayushka/app/data/models/gaushala_model.dart';
import 'package:ayushka/app/data/models/shed_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/permission_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/modules/cow_reproduction_report/cow_reproduction_report_pdf_exporter.dart';
import 'package:ayushka/app/modules/cow_reproduction_report/cow_reproduction_report_controller.dart';
import 'package:ayushka/app/modules/cow_reproduction_report/cow_reproduction_report_screen.dart';
import 'package:ayushka/app/modules/cow_reproduction_report/reproduction_report_table.dart';
import 'package:ayushka/app/modules/notification/notification_controller.dart';
import 'package:ayushka/models/permission_model.dart';

typedef _Exporter = CowReproductionReportPdfExporter;

final _deliveryTab = ReportTab.all[2];

List<ReportColumn> _defaults(ReportTab tab) =>
    tab.columns.where((c) => tab.defaultColumnIds.contains(c.id)).toList();

Future<Uint8List> _pdf(
  DeliveryReportResponse report, {
  List<ReportColumn>? columns,
  bool range = false,
  bool groupByShed = true,
}) =>
    _Exporter.generatePdfBytes(
      groupByShed: groupByShed,
      tab: _deliveryTab,
      data: ReportData.delivery(report),
      columns: columns ?? _defaults(_deliveryTab),
      sort: _deliveryTab.defaultSort,
      startDate: range ? DateTime(2026, 1, 1) : null,
      endDate: range ? DateTime(2026, 12, 23) : null,
    );

DeliveryReportRow _row(
  String tag, {
  String cattleId = '',
  int deliveries = 1,
  String date = '2026-01-10',
  String time = '00-11-13',
  int slNo = 99,
}) =>
    DeliveryReportRow(
      slNo: slNo,
      cowId: 'id-$tag',
      tagId: tag,
      cattleId: cattleId,
      totalDeliveries: deliveries,
      vetar: deliveries,
      lastDeliveryDate: date,
      deliveryTime: time,
    );

DeliveryReportResponse _report(int count) => DeliveryReportResponse(
      gaushalaName: 'ayushka_navsari',
      date: '2026-12-23',
      sheds: [
        DeliveryReportShedGroup(
          shedName: 'Shed A',
          shedNumber: '5',
          rows: List.generate(count, (i) => _row('T${i + 1}')),
        ),
      ],
    );

class _FakeApi extends GetxService implements ApiService {
  DeliveryReportResponse report = DeliveryReportResponse(
    rows: [_row('A1', time: '00-07-22'), _row('B2', time: '02-07-22')],
  );
  bool fail = false;

  @override
  Future<List<ShedModel>> getSheds({String? gaushalaId}) async => const [];

  @override
  Future<ReproductionReportResponse> fetchCowReproductionReport({
    String? gaushalaId,
    String? cowId,
    String? shedId,
    String? shedNumber,
    String? isMilking,
    String? isPregnant,
    String? date,
  }) async =>
      const ReproductionReportResponse();

  @override
  Future<DeliveryReportResponse> fetchCowDeliveryReport({
    String? gaushalaId,
    String? cowId,
    String? shedId,
    String? shedNumber,
    String? isMilking,
    String? isPregnant,
    String? date,
    String? startDate,
    String? endDate,
  }) async {
    if (fail) throw Exception('offline');
    return report;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGaushala extends GetxService implements GaushalaSessionService {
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

class _FakeStorage extends GetxService implements StorageService {
  @override
  UserModel? getUser() => null;
  final Map<String, List<String>> savedColumns = {};
  @override
  List<String>? getReportColumns(String reportKey) => savedColumns[reportKey];
  @override
  Future<bool> saveReportColumns(String reportKey, List<String> ids) async {
    savedColumns[reportKey] = ids;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePermissions extends GetxService implements PermissionService {
  @override
  final RxList<PermissionItemModel> rxPermissions = <PermissionItemModel>[].obs;
  @override
  final RxInt rxVersion = 0.obs;
  @override
  final RxBool rxIsLoading = false.obs;
  @override
  final RxBool rxIsAdmin = true.obs;
  @override
  bool get isSuperAdmin => true;
  @override
  bool get isAdmin => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotifications extends GetxController
    implements NotificationController {
  @override
  final RxInt unreadCount = 0.obs;
  @override
  int get totalUnreadCount => unreadCount.value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  group('PDF', () {
    const expectedPages = {0: 1, 1: 1, 35: 1, 70: 1, 71: 2};
    for (final MapEntry(key: count, value: pages) in expectedPages.entries) {
      test('$count rows produce a valid A4 PDF with $pages page(s)', () async {
        final bytes = await _pdf(_report(count), range: true);
        expect(latin1.decode(bytes.sublist(0, 4)), '%PDF');
        expect(_pageCount(bytes), pages);
        final box = RegExp(r'/MediaBox\s*\[\s*0\S*\s+0\S*\s+([\d.]+)\s+([\d.]+)')
            .firstMatch(latin1.decode(bytes))!;
        expect(double.parse(box.group(1)!), closeTo(595.28, 1));
        expect(double.parse(box.group(2)!), closeTo(841.89, 1));
      });
    }

    test('35 rows stay on the page with the most columns and a date range',
        () async {
      final bytes = await _pdf(
        _report(70),
        columns: _deliveryTab.columns.take(_Exporter.maxColumns).toList(),
        range: true,
      );
      expect(_lowestTextY(bytes), greaterThan(12));
    });

    test('each shed starts on a new page', () async {
      final bytes = await _pdf(DeliveryReportResponse(sheds: [
        DeliveryReportShedGroup(shedName: 'A', rows: [_row('1')]),
        DeliveryReportShedGroup(shedName: 'B', rows: [_row('2')]),
      ]));
      expect(_pageCount(bytes), 2);
    });

    test('sheds share one list when grouping is off', () async {
      final report = DeliveryReportResponse(sheds: [
        DeliveryReportShedGroup(shedName: 'A', rows: [_row('1')]),
        DeliveryReportShedGroup(shedName: 'B', rows: [_row('2')]),
      ], rows: [
        _row('1'),
        _row('2'),
      ]);
      expect(_pageCount(await _pdf(report, groupByShed: false)), 1);
      expect(_pageCount(await _pdf(report)), 2);
    });

    test('column widths always fill the half-page table', () {
      for (final tab in ReportTab.all) {
        for (int n = 1; n <= tab.columns.length; n++) {
          final widths = _Exporter.columnWidths(tab.columns.take(n).toList());
          expect(widths.fold(0.0, (a, b) => a + b), closeTo(276, 0.001));
        }
      }
    });

    test('long text is shortened, short text is kept', () {
      expect(_Exporter.fitText('TAG-1', 60), 'TAG-1');
      final long = _Exporter.fitText('x' * 80, 60);
      expect(long.length, lessThan(20));
      expect(long, endsWith('...'));
    });

    test('date range, file name and filter labels', () {
      final a = DateTime(2026, 1, 2), b = DateTime(2026, 3, 4);
      expect(_Exporter.formatDateRange('Delivery', a, b),
          'Delivery: 02-01-2026 to 04-03-2026');
      expect(_Exporter.formatDateRange('Abortion', a, null),
          'Abortion: from 02-01-2026');
      expect(_Exporter.formatDateRange('Delivery', null, b),
          'Delivery: up to 04-03-2026');
      expect(_Exporter.formatDateRange('Delivery', null, null), '');
      expect(
        _Exporter.buildFileName(_deliveryTab, ReportData.delivery(_report(1))),
        'Delivery_Report_2026-12-23.pdf',
      );
      expect(_Exporter.resolveFilterLabel(isMilking: 'all', isPregnant: 'all'),
          '');
      expect(
          _Exporter.resolveFilterLabel(isMilking: 'true', isPregnant: 'false'),
          'Milking + Non-Pregnant');
    });
  });

  group('Columns', () {
    test('SR. No., Cow ID and the main columns are shown by default', () {
      expect(
        ReportTab.all.map((t) => _defaults(t).map((c) => c.label).toList()),
        [
          [
            'SR. No.',
            'Cow ID',
            'Last Pregnancy Time',
            'Last Delivery Time',
            'Vetar',
          ],
          ['SR. No.', 'Cow ID', 'Type', 'Last Pregnancy Time', 'Vetar'],
          ['SR. No.', 'Cow ID', 'Last Delivery Time', 'Vetar'],
          ['SR. No.', 'Cow ID', 'Abortion Date'],
        ],
      );
    });

    test('cells use tagId then cattleId, and keep deliveryTime unchanged', () {
      final r = ReportRowData.delivery(_row('T1', cattleId: 'C1'));
      expect(r.cell('cowId').text, 'T1');
      expect(r.cell('deliveryTime').text, '00-11-13');
      expect(
        ReportRowData.delivery(_row('', cattleId: 'C1')).cell('cowId').text,
        'C1',
      );
    });

    test('last pregnancy time is shown for cows not pregnant now', () {
      final r = ReportRowData.reproduction(ReproductionReportRow.fromJson({
        'pregnancy': {
          'isPregnant': false,
          'pregTime': '',
          'lastPregnancyTime': '01-06-22',
        },
        'vetar': 3,
        'delivery': {'deliveryTime': '00-01-05', 'totalDeliveries': 1},
      }));
      expect(r.cell('deliveries').text, '3');
      expect(r.cell('pregnantTime').text, '01-06-22');
      expect(r.cell('deliveryTime').text, '00-01-05');
    });

    test('delivery tab shows all deliveries, not only those in the range', () {
      final r = ReportRowData.delivery(
          DeliveryReportRow.fromJson({'totalDeliveries': 1, 'vetar': 3}));
      expect(r.cell('deliveries').text, '3');
    });

    test('vetar is shown in the pregnancy tab', () {
      final r = ReportRowData.pregnancy(
          CowPregnantReportRow.fromJson({'vetar': 2}));
      expect(r.cell('deliveries').text, '2');
    });

    test('dates: valid, blank and invalid', () {
      expect(formatReportDate('2026-02-05'), '05-02-2026');
      expect(formatReportDate(''), '');
      expect(formatReportDate('unknown'), 'unknown');
      expect(formatReportDate('2026-02-31'), '2026-02-31');
    });
  });

  group('Sorting', () {
    final rows = [
      _row('10', time: '', deliveries: 2),
      _row('2', time: '00-02-22', deliveries: 10),
      _row('1', time: '02-10-22', deliveries: 1),
    ].map(ReportRowData.delivery).toList();
    List<String> order(String column, bool asc) =>
        arrangeRows(rows, ReportSort(column, ascending: asc))
            .map((r) => '${r.srNo}:${r.row.tagId}')
            .toList();

    test('elapsed times sort by length and blanks stay last both ways', () {
      expect(order('deliveryTime', true), ['1:2', '2:1', '3:10']);
      expect(order('deliveryTime', false), ['1:1', '2:2', '3:10']);
    });

    test('IDs and counts sort by number, not by text', () {
      expect(order('cowId', true), ['1:1', '2:2', '3:10']);
      expect(order('deliveries', false), ['1:2', '2:10', '3:1']);
    });

    test('SR. No. descending keeps the original numbers', () {
      expect(order('srNo', false), ['3:1', '2:2', '1:10']);
    });

    test('every column of every tab sorts without errors', () {
      final data = [
        [
          const ReproductionReportRow(tagId: '1'),
          const ReproductionReportRow(
            tagId: '2',
            pregnancy: ReproductionPregnancyInfo(
              isPregnant: true,
              expectedCalvingDate: '2026-05-01',
            ),
          ),
        ].map(ReportRowData.reproduction).toList(),
        [
          const CowPregnantReportRow(tagId: '1'),
          const CowPregnantReportRow(tagId: '2', pregDate: '2026-05-01'),
        ].map(ReportRowData.pregnancy).toList(),
        rows,
        [
          const AbortionReportRow(tagId: '1'),
          const AbortionReportRow(tagId: '2', lastAbortionReason: 'x'),
        ].map(ReportRowData.abortion).toList(),
      ];
      for (int t = 0; t < 4; t++) {
        for (final c in ReportTab.all[t].columns) {
          for (final asc in [true, false]) {
            expect(
              arrangeRows(data[t], ReportSort(c.id, ascending: asc)).length,
              data[t].length,
            );
          }
        }
      }
    });
  });

  test('PDF data skips cows without a record and sheds left empty', () {
    final data = ReportData.delivery(DeliveryReportResponse(sheds: [
      DeliveryReportShedGroup(
        shedName: 'A',
        rows: [_row('1'), _row('2', deliveries: 0)],
      ),
      DeliveryReportShedGroup(shedName: 'B', rows: [_row('3', deliveries: 0)]),
    ])).where((r) => r.hasRecord);
    expect(data.sheds.map((s) => s.shedName), ['A']);
    expect(data.sheds.single.rows.map((r) => r.tagId), ['1']);
  });

  testWidgets('columns, sorting and PDF export work on screen',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = _FakeApi();
    Get.put<ApiService>(api);
    Get.put<GaushalaSessionService>(_FakeGaushala());
    final storage = _FakeStorage();
    // Saved before the date column was replaced by the elapsed time
    storage.savedColumns['delivery'] = ['srNo', 'cowId', 'deliveryDate'];
    Get.put<StorageService>(storage);
    Get.put<PermissionService>(_FakePermissions());
    Get.put<NotificationController>(_FakeNotifications());
    final controller = Get.put(CowReproductionReportController());

    await tester.pumpWidget(
      const GetMaterialApp(home: CowReproductionReportScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Download PDF'), findsOneWidget);

    controller.setTab(2);
    await tester.pumpAndSettle();
    final button = find.ancestor(
      of: find.text('Download PDF'),
      matching: find.bySubtype<ElevatedButton>(),
    );

    // Only cows with a delivery are counted as delivered
    final loaded = controller.deliveryReport.value;
    controller.deliveryReport.value = DeliveryReportResponse(
      totalCows: 107,
      totalDeliveries: 5,
      rows: [_row('A1', deliveries: 5), _row('B2', deliveries: 0)],
    );
    await tester.pumpAndSettle();
    expect(find.text('Total Cows Delivered'), findsOneWidget);
    expect(find.text('107'), findsNothing);
    controller.deliveryReport.value = loaded;
    controller.abortionReport.value = const AbortionReportResponse(
      totalCows: 107,
      totalAbortions: 5,
      rows: [
        AbortionReportRow(tagId: 'A1', totalAbortions: 5),
        AbortionReportRow(tagId: 'B2'),
      ],
    );
    controller.currentTabIndex.value = 3;
    await tester.pumpAndSettle();
    expect(find.text('Total Cows Affected'), findsOneWidget);
    expect(find.text('107'), findsNothing);
    controller.currentTabIndex.value = 2;
    await tester.pumpAndSettle();

    // Default: three columns, oldest delivery first
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(find.text('Breeding Status'), findsNothing);
    expect(y('B2'), lessThan(y('A1')));
    await tester.tap(find.text('Last Delivery Time'));
    await tester.pumpAndSettle();
    expect(y('A1'), lessThan(y('B2')));

    // Add one column, remove another; the choice is saved
    await tester.tap(find.text('Columns (3/9)'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'Vetar'));
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'SR. No.'));
    await tester.pumpAndSettle();
    expect(find.text('Columns (3/9)'), findsOneWidget);
    expect(storage.savedColumns['delivery'],
        ['cowId', 'deliveryTime', 'deliveries']);
    expect(find.text('00-07-22'), findsOneWidget);
    controller.toggleColumn('cowId');
    controller.toggleColumn('deliveries');
    controller.toggleColumn('deliveryTime'); // last one stays
    expect(controller.visibleColumns.map((c) => c.id), ['deliveryTime']);
    await tester.pumpAndSettle();
    expect(find.text('Columns (1/9)'), findsOneWidget);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Select All'));
    await tester.pumpAndSettle();
    expect(find.text('Columns (9/9)'), findsOneWidget);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Clear All'));
    await tester.pumpAndSettle();
    expect(controller.visibleColumns.map((c) => c.id), ['cowId']);
    expect(storage.savedColumns['delivery'], ['cowId']);
    controller.resetColumns();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Columns (4/9)')); // closes the menu
    await tester.pumpAndSettle();
    expect(find.text('Columns (4/9)'), findsOneWidget);

    bool enabled() => tester.widget<ElevatedButton>(button).enabled;
    expect(enabled(), isTrue);

    controller.isLoading.value = true;
    await tester.pump();
    expect(enabled(), isFalse);
    controller.isLoading.value = false;
    controller.isExporting.value = true;
    await tester.pump();
    expect(enabled(), isFalse);
    controller.isExporting.value = false;
    await tester.pump();

    Future<void> tapAndExpect(String title) async {
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(title), findsOneWidget);
      expect(controller.isExporting.value, isFalse);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    }

    await tapAndExpect('PDF Downloaded');

    for (final c in _deliveryTab.columns) {
      if (!controller.visibleColumns.contains(c)) controller.toggleColumn(c.id);
    }
    await tester.pump();
    await tapAndExpect('Too Many Columns');

    controller.setCowSearchQuery('no such cow');
    await tester.pump();
    await tapAndExpect('No Data to Export');

    // A failed reload must not export the previous filters' data.
    controller.setCowSearchQuery('');
    api.fail = true;
    await controller.fetchCurrentTabReport();
    await tester.pump();
    await tapAndExpect('No Data to Export');
  });
}

int _pageCount(Uint8List bytes) =>
    RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(bytes)).length;

/// Lowest absolute text position, following the PDF's nested transforms.
double _lowestTextY(Uint8List bytes) {
  final raw = latin1.decode(bytes);
  double lowest = double.infinity;
  for (final m
      in RegExp(r'stream\r?\n([\s\S]*?)\r?\nendstream').allMatches(raw)) {
    String text;
    try {
      text = latin1.decode(zlib.decode(latin1.encode(m.group(1)!)));
    } catch (_) {
      continue;
    }
    double scale = 1, y = 0;
    final stack = <(double, double)>[];
    final ops = RegExp(
      r'([-\d.]+) [-\d.]+ [-\d.]+ ([-\d.]+) ([-\d.]+) ([-\d.]+) cm\b|([-\d.]+) ([-\d.]+) Td\b|\bq\b|\bQ\b',
    );
    for (final op in ops.allMatches(text)) {
      final token = op.group(0)!;
      if (token == 'q') {
        stack.add((scale, y));
      } else if (token == 'Q') {
        (scale, y) = stack.removeLast();
      } else if (token.endsWith('cm')) {
        y += double.parse(op.group(4)!) * scale;
        scale *= double.parse(op.group(2)!);
      } else {
        final at = y + double.parse(op.group(6)!) * scale;
        if (at < lowest) lowest = at;
      }
    }
  }
  expect(lowest.isFinite, isTrue);
  return lowest;
}
