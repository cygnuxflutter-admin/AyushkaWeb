import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ayushka/app/data/models/cow_model.dart';
import 'package:ayushka/app/data/models/gaushala_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/permission_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/modules/cow/cow_controller.dart';
import 'package:ayushka/app/modules/cow/models/cow_table_column.dart';

class MockApiService extends GetxService implements ApiService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockStorageService extends GetxService implements StorageService {
  @override
  UserModel? getUser() => UserModel.fromJson({
        'id': 'u1',
        'name': 'Admin',
        'username': 'admin',
        'email': 'admin@ayushka.com',
        'role': {'id': 'r1', 'roleName': 'Admin', 'isDefault': true},
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockPermissionService extends GetxService implements PermissionService {
  @override
  bool canView(String module, String subModule) => true;
  @override
  bool canAdd(String module, String subModule) => true;
  @override
  bool canEdit(String module, String subModule) => true;
  @override
  bool canDelete(String module, String subModule) => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockGaushalaSessionService extends GetxService implements GaushalaSessionService {
  @override
  final Rxn<GaushalaModel> selectedGaushala = Rxn<GaushalaModel>();
  @override
  String get selectedGaushalaId => '';
  @override
  Future<void> initSession({UserModel? user, bool isLogin = false}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.put<ApiService>(MockApiService());
    Get.put<StorageService>(MockStorageService());
    Get.put<PermissionService>(MockPermissionService());
    Get.put<GaushalaSessionService>(MockGaushalaSessionService());
  });

  tearDown(() {
    Get.reset();
  });

  group('Cattle Table Pagination & 24 Columns Tests', () {
    test('CowTableColumn defines exactly 24 columns with proper labels and widths', () {
      expect(CowTableColumn.values.length, 24);
      expect(CowTableColumn.name.label, 'NAME');
      expect(CowTableColumn.tag.label, 'TAG #');
      expect(CowTableColumn.calvings.label, 'વેતર (CALVINGS)');
      expect(CowTableColumn.lastCalvingDate.label, 'છેલ્લી વિયાણની તારીખ');
      expect(CowTableColumn.calvingDuration.label, 'વિયાણનો સમય (YY-MM-DD)');
      expect(CowTableColumn.calf.label, 'વાછરડું');
      expect(CowTableColumn.falitDate.label, 'ફલિત તારીખ');
      expect(CowTableColumn.pregnancyDuration.label, 'ગાભણનો સમય (YY-MM-DD)');
      expect(CowTableColumn.pregnant.label, 'PREGNANT');
      expect(CowTableColumn.milking.label, 'MILKING');
      expect(CowTableColumn.lastMating.label, 'LAST MATING');
      expect(CowTableColumn.shed.label, 'SHED');
      expect(CowTableColumn.status.label, 'STATUS');
      expect(CowTableColumn.notes.label, 'NOTES');
    });

    test('Controller rowsPerPage defaults to 5 and paginates items smoothly', () {
      final controller = Get.put(CowController());

      // Verify default rowsPerPage is 5
      expect(controller.rowsPerPage.value, 5);
      expect(controller.currentPage.value, 1);

      // Populate dummy cows (e.g. 15 items)
      final dummyCows = List.generate(
        15,
        (i) => CowModel(
          id: 'cow_$i',
          tagId: '${i + 1}',
          isActive: true,
          isFemale: true,
        ),
      );
      controller.cows.assignAll(dummyCows);

      // With rowsPerPage = 5, page 1 should have exactly 5 cows
      expect(controller.paginatedCows.length, 5);
      expect(controller.paginatedCows.first.tagId, '1');
      expect(controller.paginatedCows.last.tagId, '5');
      expect(controller.totalPages, 3);

      // Change to page 2
      controller.setPage(2);
      expect(controller.currentPage.value, 2);
      expect(controller.paginatedCows.length, 5);
      expect(controller.paginatedCows.first.tagId, '6');
      expect(controller.paginatedCows.last.tagId, '10');

      // Change rowsPerPage to 10
      controller.setRowsPerPage(10);
      expect(controller.rowsPerPage.value, 10);
      expect(controller.currentPage.value, 1); // resets to page 1
      expect(controller.paginatedCows.length, 10);
      expect(controller.totalPages, 2);

      // Change rowsPerPage to 500 (supports up to 500)
      controller.setRowsPerPage(500);
      expect(controller.rowsPerPage.value, 500);
      expect(controller.paginatedCows.length, 15);
      expect(controller.totalPages, 1);
    });

    test('visibleTableColumns allows toggling and resetting 24 columns', () {
      final controller = Get.put(CowController());

      expect(controller.visibleTableColumns.length, 24);

      // Toggle off a column
      controller.toggleTableColumn(CowTableColumn.notes);
      expect(controller.visibleTableColumns.contains(CowTableColumn.notes), isFalse);
      expect(controller.visibleTableColumns.length, 23);

      // Toggle it back on
      controller.toggleTableColumn(CowTableColumn.notes);
      expect(controller.visibleTableColumns.contains(CowTableColumn.notes), isTrue);
      expect(controller.visibleTableColumns.length, 24);

      // Reset
      controller.toggleTableColumn(CowTableColumn.damTag);
      controller.toggleTableColumn(CowTableColumn.sireTag);
      expect(controller.visibleTableColumns.length, 22);

      controller.resetTableColumns();
      expect(controller.visibleTableColumns.length, 24);
    });

    test('RowHoverManager targets only hovered and unhovered row without broad rebuilds', () {
      final manager = RowHoverManager();

      final notifier0 = manager.notifierFor(0);
      final notifier1 = manager.notifierFor(1);
      final notifier2 = manager.notifierFor(2);

      expect(notifier0.value, isFalse);
      expect(notifier1.value, isFalse);
      expect(notifier2.value, isFalse);

      // Hover row 0
      manager.onRowHover(0);
      expect(notifier0.value, isTrue);
      expect(notifier1.value, isFalse);
      expect(notifier2.value, isFalse);

      // Move hover to row 1
      manager.onRowHover(1);
      expect(notifier0.value, isFalse); // row 0 cleared
      expect(notifier1.value, isTrue);  // row 1 highlighted
      expect(notifier2.value, isFalse); // row 2 untouched

      // Exit table
      manager.onRowExit(1);
      expect(notifier0.value, isFalse);
      expect(notifier1.value, isFalse);
      expect(notifier2.value, isFalse);

      manager.dispose();
    });

    test('setRowsPerPage triggers isChangingPageSize loading indicator', () {
      final controller = Get.put(CowController());
      expect(controller.isChangingPageSize.value, isFalse);

      controller.setRowsPerPage(500);
      expect(controller.rowsPerPage.value, 500);
      expect(controller.isChangingPageSize.value, isTrue);
    });
  });
}
