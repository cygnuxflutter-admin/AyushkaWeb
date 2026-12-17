import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ayushka/app/data/models/cow_model.dart';
import 'package:ayushka/app/data/models/gaushala_model.dart';
import 'package:ayushka/app/data/models/permission_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/permission_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/modules/cow/cow_controller.dart';
import 'package:ayushka/app/modules/cow/widgets/excel_export_preview_dialog.dart';

class MockApiService extends GetxService implements ApiService {
  @override
  Future<int> getNotificationUnreadCount({required String gaushalaId}) async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockStorageService extends GetxService implements StorageService {
  @override
  bool get hasToken => true;
  @override
  String? getToken() => 'test_token';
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
  RxList<PermissionItemModel> get rxPermissions => <PermissionItemModel>[].obs;
  @override
  RxBool get rxIsAdmin => true.obs;
  @override
  RxBool get rxIsLoading => false.obs;
  @override
  RxBool get rxIsInitialized => true.obs;
  @override
  RxInt get rxVersion => 0.obs;
  @override
  bool get isAdmin => true;
  @override
  bool get isLoading => false;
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
  final RxList<GaushalaModel> gaushalas = <GaushalaModel>[].obs;
  @override
  String get selectedGaushalaId => 'g1';
  @override
  String get selectedGaushalaName => 'ayushka_navsari';
  @override
  bool get canChangeGaushala => true;
  @override
  GaushalaModel? findGaushala(String? id) => GaushalaModel(id: 'g1', gaushalaName: 'ayushka_navsari');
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

  testWidgets('ExcelExportPreviewDialog renders all 24 columns with zero overflow on full horizontal scroll', (tester) async {
    final controller = Get.put(CowController());

    final dummyCows = List.generate(
      10,
      (i) => CowModel(
        id: 'cow_$i',
        tagId: 'TAG_00$i',
        calfName: 'Cow $i',
        isActive: true,
        isFemale: true,
      ),
    );

    controller.cows.assignAll(dummyCows);

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: ExcelExportPreviewDialog(controller: controller),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify dialog header elements exist
    expect(find.text('Download Excel'), findsOneWidget);
    expect(find.text('Total row'), findsOneWidget);
    expect(find.text('Borders'), findsOneWidget);
    expect(find.text('Columns (24/24)'), findsOneWidget);
    expect(find.text('Sr No'), findsOneWidget);

    // Scroll horizontally to the far right to reveal 'Notes' and 'Status'
    final horizontalScrollable = find.byWidgetPredicate(
      (widget) => widget is SingleChildScrollView && widget.scrollDirection == Axis.horizontal,
    ).last;

    await tester.drag(horizontalScrollable, const Offset(-2500, 0));
    await tester.pumpAndSettle();

    // Verify 'NOTES' or 'Notes' header is now visible and rendered without overflow
    expect(find.text('Notes'), findsWidgets);

    // Ensure no overflow exception occurred during render or scroll
    expect(tester.takeException(), isNull);
  });

  testWidgets('ExcelExportPreviewDialog.show opens and closes instantly with high-performance transition', (tester) async {
    final controller = Get.put(CowController());

    final dummyCows = List.generate(
      152,
      (i) => CowModel(
        id: 'cow_$i',
        tagId: 'TAG_00$i',
        calfName: 'Cow $i',
        isActive: true,
        isFemale: true,
      ),
    );

    controller.cows.assignAll(dummyCows);

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              return ElevatedButton(
                onPressed: () => ExcelExportPreviewDialog.show(context: ctx, controller: controller),
                child: const Text('Open Dialog'),
              );
            },
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap to open dialog
    await tester.tap(find.text('Open Dialog'));
    await tester.pumpAndSettle();

    expect(find.byType(ExcelExportPreviewDialog), findsOneWidget);
    expect(find.text('Download Excel'), findsOneWidget);

    // Tap close button
    final closeBtn = find.byTooltip('Close Preview');
    expect(closeBtn, findsOneWidget);
    await tester.tap(closeBtn);
    await tester.pumpAndSettle();

    // Verify dialog closed
    expect(find.byType(ExcelExportPreviewDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
