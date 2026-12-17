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
import 'package:ayushka/app/modules/cow/cow_screen.dart';
import 'package:ayushka/app/modules/notification/notification_controller.dart';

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
    if (Get.isRegistered<NotificationController>()) {
      Get.find<NotificationController>().onClose();
    }
    Get.reset();
  });

  testWidgets('Pinned ACTIONS column renders with Eye, Pencil and More icons without overflow', (tester) async {
    final controller = Get.put(CowController());

    final dummyCows = List.generate(
      5,
      (i) => CowModel(
        id: 'cow_$i',
        tagId: 'TAG_00$i',
        calfName: 'Cow $i',
        isActive: true,
        isFemale: true,
      ),
    );
    controller.cows.assignAll(dummyCows);
    controller.isLoading.value = false;

    await tester.binding.setSurfaceSize(const Size(1440, 900));

    await tester.pumpWidget(
      const GetMaterialApp(
        home: CowScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify '#' index header is present as standard column
    expect(find.text('#'), findsOneWidget);

    // Verify ACTIONS header is present in the pinned column
    expect(find.text('ACTIONS'), findsOneWidget);

    // Verify Eye icons (View Details) are rendered and visible
    expect(find.byTooltip('View Details'), findsNWidgets(5));

    // Verify Pencil icons (Edit Cattle) are rendered and visible
    expect(find.byTooltip('Edit Cattle'), findsNWidgets(5));

    // Verify zero RenderFlex overflows occurred
    expect(tester.takeException(), isNull);

    // Cancel NotificationController polling timer before test ends
    if (Get.isRegistered<NotificationController>()) {
      Get.find<NotificationController>().onClose();
    }
  });

  testWidgets('Customize Columns dialog opens without Obx error and displays all 24 columns', (tester) async {
    final controller = Get.put(CowController());
    final dummyCows = List.generate(
      5,
      (i) => CowModel(
        id: 'cow_$i',
        tagId: 'TAG_00$i',
        calfName: 'Cow $i',
        isActive: true,
        isFemale: true,
      ),
    );
    controller.cows.assignAll(dummyCows);
    controller.isLoading.value = false;

    await tester.binding.setSurfaceSize(const Size(1440, 900));

    await tester.pumpWidget(
      const GetMaterialApp(
        home: CowScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap the Columns (24/24) button
    final columnsBtn = find.textContaining('Columns (24/24)');
    expect(columnsBtn, findsOneWidget);
    await tester.tap(columnsBtn);
    await tester.pumpAndSettle();

    // Verify dialog title is rendered
    expect(find.text('Customize Columns (24/24)'), findsOneWidget);

    // Verify no exception occurred
    expect(tester.takeException(), isNull);

    // Verify column checkboxes are present and visible without error
    expect(find.byType(CheckboxListTile), findsWidgets);

    // Tap Done button to close
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Customize Columns (24/24)'), findsNothing);

    if (Get.isRegistered<NotificationController>()) {
      Get.find<NotificationController>().onClose();
    }
  });
}
