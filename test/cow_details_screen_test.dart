import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ayushka/app/data/models/cow_model.dart';
import 'package:ayushka/app/data/models/gaushala_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/data/services/permission_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/modules/cow/cow_controller.dart';
import 'package:ayushka/app/modules/cow/cow_details_controller.dart';
import 'package:ayushka/app/modules/cow/cow_details_screen.dart';
import 'package:ayushka/app/routes/app_routes.dart';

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

  final testCow = CowModel.fromJson({
    'id': '6ac785eb80123456789abcde',
    'tag_id': 'JARSHI001',
    'calf_name': 'Kaveri',
    'is_female': true,
    'is_active': true,
    'calf_weight': 120,
    'dob': '2026-10-08T00:00:00.000Z',
    'breed': {'id': 'b1', 'breedName': 'Jarshi'},
    'type': {'id': 't1', 'typeName': 'Dry'},
    'shed_id': {'id': 's1', 'shedName': 'Vishvakarma', 'shedNumber': 'SHED-001'},
    'gaushala_id': {'id': 'g1', 'gaushalaName': 'ayushka'},
    'dam': {'id': 'd1', 'tag_id': 'DAM-99'},
    'sire': {'id': 's1', 'tag_id': 'SIRE-88'},
    'remark': 'Healthy and responsive cattle.',
    'created_at': '2026-10-08T10:00:00.000Z',
  });

  testWidgets('CowDetailsScreen renders cleanly in mobile viewport without overflow', (WidgetTester tester) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;

    final controller = Get.put(CowDetailsController());
    controller.cow.value = testCow;

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.cowDetails,
        getPages: [
          GetPage(
            name: AppRoutes.cowDetails,
            page: () => const CowDetailsScreen(),
          ),
          GetPage(
            name: AppRoutes.editCow,
            page: () => const Scaffold(body: Text('EditCowPage')),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // Verify tag ID, badges, and alias are visible
    expect(find.text('JARSHI001'), findsWidgets);
    expect(find.text('Alias: "Kaveri"'), findsOneWidget);
    expect(find.text('Stage: Dry'), findsOneWidget);
    expect(find.text('Jarshi'), findsWidgets);

    // Verify KPI Micro-cards
    expect(find.text('WEIGHT'), findsOneWidget);
    expect(find.text('120 kg'), findsOneWidget);
    expect(find.text('HOUSING SHED'), findsOneWidget);
    expect(find.text('SHED-001'), findsWidgets);

    // Verify bottom action bar has buttons without truncation
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text('Edit Cattle'), findsOneWidget);

    final historyText = tester.renderObject<RenderParagraph>(find.text('History'));
    expect(historyText.didExceedMaxLines, isFalse);

    final transferText = tester.renderObject<RenderParagraph>(find.text('Transfer'));
    expect(transferText.didExceedMaxLines, isFalse);

    final editCowText = tester.renderObject<RenderParagraph>(find.text('Edit Cattle'));
    expect(editCowText.didExceedMaxLines, isFalse);

    // Verify tapping Edit Cattle navigates to edit screen
    await tester.tap(find.text('Edit Cattle'));
    await tester.pumpAndSettle();
    expect(find.text('EditCowPage'), findsOneWidget);
  });

  testWidgets('CowDetailsScreen renders bottom buttons cleanly on narrow 320px viewport', (WidgetTester tester) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1.0;

    final controller = Get.put(CowDetailsController());
    controller.cow.value = testCow;

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.cowDetails,
        getPages: [
          GetPage(
            name: AppRoutes.cowDetails,
            page: () => const CowDetailsScreen(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('History'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text('Edit Cattle'), findsOneWidget);

    final historyText = tester.renderObject<RenderParagraph>(find.text('History'));
    expect(historyText.didExceedMaxLines, isFalse);

    final transferText = tester.renderObject<RenderParagraph>(find.text('Transfer'));
    expect(transferText.didExceedMaxLines, isFalse);

    final editCowText = tester.renderObject<RenderParagraph>(find.text('Edit Cattle'));
    expect(editCowText.didExceedMaxLines, isFalse);
  });

  testWidgets('CowController openCowDetailsDialog navigates to AppRoutes.cowDetails on mobile width', (WidgetTester tester) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;

    final cowController = Get.put(CowController());

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.cows,
        getPages: [
          GetPage(
            name: AppRoutes.cows,
            page: () => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => cowController.openCowDetailsDialog(context, testCow),
                  child: const Text('OpenDetails'),
                ),
              ),
            ),
          ),
          GetPage(
            name: AppRoutes.cowDetails,
            page: () => const Scaffold(body: Text('CowDetailsMobileScreen')),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('OpenDetails'), findsOneWidget);
    await tester.tap(find.text('OpenDetails'));
    await tester.pumpAndSettle();

    expect(find.text('CowDetailsMobileScreen'), findsOneWidget);
  });
}
