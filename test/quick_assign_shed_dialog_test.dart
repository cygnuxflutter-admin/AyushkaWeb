import 'package:ayushka/app/data/models/cow_model.dart';
import 'package:ayushka/app/data/models/shed_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/modules/dashboard/dashboard_controller.dart';
import 'package:ayushka/app/modules/dashboard/widgets/quick_assign_shed_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeController extends DashboardController {
  String? shedId;
  DateTime? date;

  @override
  Future<List<ShedModel>> fetchActiveSheds() async => const [
        ShedModel(id: 's1', shedName: 'One', shedNumber: 'SHED-1'),
        ShedModel(id: 's2', shedName: 'Two', shedNumber: 'SHED-2'),
      ];

  @override
  Future<bool> assignCowToShed({
    required List<String> cowIds,
    required String targetShedId,
    String reason = '',
    DateTime? transferDate,
  }) async {
    shedId = targetShedId;
    date = transferDate;
    return false;
  }
}

void main() {
  tearDown(Get.reset);

  for (final size in const [Size(1280, 900), Size(375, 812)]) {
    testWidgets('shed must be chosen and is visible with 58 cattle at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      await Get.putAsync(() => StorageService().init());
      Get.put(ApiService());
      final controller = _FakeController();
      final cows = List.generate(
        58,
        (i) => CowModel.fromJson({'_id': 'c$i', 'tag_id': '$i', 'isFemale': true}),
      );

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: QuickAssignShedDialog(unassignedCows: cows, controller: controller),
        ),
      ));
      await tester.pumpAndSettle();

      // Nothing is preselected, and submitting is blocked.
      expect(find.text('Select shed'), findsOneWidget);
      final dropdown = find.byType(DropdownButton<ShedModel>);
      expect(dropdown.hitTestable(), findsOneWidget);
      await tester.tap(find.text('Select a shed'));
      await tester.pumpAndSettle();
      expect(controller.shedId, isNull);

      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('SHED-2').last);
      await tester.pumpAndSettle();

      // Change the date to the 1st of the current month.
      await tester.ensureVisible(find.text('Change'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1').hitTestable().last);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Assign 1 to SHED-2'));
      await tester.pumpAndSettle();
      expect(controller.shedId, 's2');
      expect(controller.date?.day, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
