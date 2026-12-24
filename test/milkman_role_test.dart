import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ayushka/app/core/values/permission_constants.dart';
import 'package:ayushka/app/core/widgets/header_user_profile_badge.dart';
import 'package:ayushka/app/data/models/cow_model.dart';
import 'package:ayushka/app/data/models/gaushala_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/models/worker_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/permission_service.dart';
import 'package:ayushka/app/data/services/session_manager.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/modules/dashboard/widgets/web_sidebar.dart';
import 'package:ayushka/app/routes/app_routes.dart';
import 'package:ayushka/app/routes/permission_middleware.dart';
import 'package:ayushka/models/permission_model.dart';
import 'package:ayushka/modules/milk/controllers/milk_controller.dart';
import 'package:ayushka/modules/milk/services/milk_api_service.dart';
import 'package:ayushka/modules/milk/views/dialogs/add_production_dialog.dart';
import 'package:ayushka/modules/milk/views/milk_entry_screen.dart';

const _gaushala = GaushalaModel(id: 'g1', gaushalaName: 'ayushka_navsari');

final _cows = [
  for (var i = 1; i <= 12; i++)
    CowModel(id: 'cow-$i', tagId: 'TAG-$i', calfName: 'Gauri $i', isMilking: true),
];

const _workers = [
  WorkerModel(id: 'w-1', gaushalaId: 'g1', departmentId: 'd-1', name: 'Ramesh'),
  WorkerModel(id: 'w-2', gaushalaId: 'g1', departmentId: 'd-1', name: 'Suresh'),
];

/// Serves the cow and worker lookups and records every other call by name.
class _FakeApiService extends GetxService implements ApiService {
  final List<String> calls = [];

  final List<String> gaushalaFetches = [];

  @override
  Future<List<GaushalaModel>> getGaushalas() async {
    gaushalaFetches.add('announced');
    return const [_gaushala];
  }

  @override
  Future<List<GaushalaModel>> getGaushalasSilently() async {
    gaushalaFetches.add('silent');
    return const [_gaushala];
  }

  @override
  Future<UserPermissionsResponse> getMyPermissions() async =>
      const UserPermissionsResponse(userId: 'u', role: 'MilkMan');

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString();
    calls.add(name);
    if (invocation.memberName == #getCows) {
      return Future.value(CowListResponse(allCows: _cows));
    }
    if (invocation.memberName == #getWorkers) {
      return Future.value(
        const WorkerPaginatedResult(items: _workers, total: 2, page: 1, limit: 300, totalPages: 1),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

/// Answers every request with "403 Access denied", as the API does for a role
/// that may not read a resource.
class _AccessDeniedAdapter implements dio.HttpClientAdapter {
  @override
  Future<dio.ResponseBody> fetch(
    dio.RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return dio.ResponseBody.fromString(
      jsonEncode({'success': false, 'message': 'Access denied: You do not have access to GAUSHALA_LIST', 'data': null}),
      403,
      headers: {
        dio.Headers.contentTypeHeader: [dio.Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Accepts production entries and records anything else that gets requested.
class _FakeMilkApiService extends GetxService implements MilkApiService {
  final List<Map<String, dynamic>> bulkBodies = [];
  final List<String> otherCalls = [];

  @override
  Future<Map<String, dynamic>> createBulkProduction(Map<String, dynamic> body) async {
    bulkBodies.add(body);
    return {'success': true};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    otherCalls.add(invocation.memberName.toString());
    return super.noSuchMethod(invocation);
  }
}

const _milkMan = UserModel(
  id: 'u-milk',
  name: 'Kanu Bharwad',
  email: 'kanu@ayushka.com',
  role: 'milkMan',
  gaushalaId: 'g1',
  gaushalaName: 'ayushka_navsari',
);
const _admin = UserModel(id: 'u-admin', name: 'Navsari Head', email: 'head@ayushka.com', role: 'Admin');
const _staff = UserModel(id: 'u-staff', name: 'Field Staff', email: 'staff@ayushka.com', role: 'User');

PermissionItemModel _milkProductionPermission({bool canAdd = false}) {
  return PermissionItemModel(
    moduleId: 'm-milk',
    moduleCode: PermissionModules.milkMgmt,
    moduleName: 'Milk Management',
    subModuleCode: PermissionSubModules.milkProduction,
    subModuleName: 'Milk Production',
    canView: true,
    canAdd: canAdd,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;
  late _FakeApiService apiService;
  late _FakeMilkApiService milkApi;
  late PermissionService permissionService;

  setUp(() async {
    Get.reset();
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    storageService = await Get.putAsync(() => StorageService().init());
    await SessionManager.clear();
    apiService = _FakeApiService();
    Get.put<ApiService>(apiService);
    milkApi = _FakeMilkApiService();
    Get.put<MilkApiService>(milkApi);
    permissionService = Get.put(PermissionService());
    final gaushalaService = Get.put(GaushalaSessionService());
    gaushalaService.selectedGaushala.value = _gaushala;
  });

  tearDown(() {
    Get.delete<MilkController>(force: true);
  });

  Future<void> signIn(UserModel user, {List<PermissionItemModel> permissions = const []}) async {
    await storageService.saveToken('token');
    await storageService.saveUser(user);
    await storageService.saveUserPermissions(permissions, false);
    permissionService.loadFromCache();
  }

  group('MilkMan role detection', () {
    test('ignores case, spaces, underscores and hyphens', () {
      for (final role in ['milkMan', 'MilkMan', 'MILKMAN', 'Milk Man', 'milk_man', 'milk-man', ' milkman ']) {
        expect(UserModel(id: 'x', name: 'x', email: 'x', role: role).isMilkMan, isTrue, reason: role);
      }
      for (final role in ['User', 'Admin', 'Milk Manager', 'Milkmaid', '']) {
        expect(UserModel(id: 'x', name: 'x', email: 'x', role: role).isMilkMan, isFalse, reason: role);
      }
    });

    test('a MilkMan is not treated as an admin', () {
      expect(_milkMan.isAdmin, isFalse);
      expect(_milkMan.isSuperAdmin, isFalse);
    });
  });

  group('MilkMan route lock', () {
    RouteSettings? redirect(String route) => RoutePermissionRegistry.forRoute(route).redirect(route);

    test('every other route sends a MilkMan to milk entry', () async {
      await signIn(_milkMan);
      for (final route in [
        AppRoutes.dashboard,
        AppRoutes.milk,
        AppRoutes.milkSummary,
        AppRoutes.cows,
        AppRoutes.roles,
        AppRoutes.users,
        AppRoutes.notifications,
        AppRoutes.forbidden,
      ]) {
        expect(redirect(route)?.name, AppRoutes.milkEntry, reason: route);
      }
    });

    test('a MilkMan stays on milk entry', () async {
      await signIn(_milkMan);
      expect(redirect(AppRoutes.milkEntry), isNull);
      expect(
        RoutePermissionRegistry.forRoute(AppRoutes.milkEntry).redirect('${AppRoutes.milkEntry}?from=login'),
        isNull,
      );
    });

    test('other users are not pushed to milk entry and need add permission to open it', () async {
      await signIn(_admin);
      expect(redirect(AppRoutes.dashboard), isNull);
      expect(redirect(AppRoutes.milkEntry), isNull);

      await signIn(_staff, permissions: [_milkProductionPermission(canAdd: true)]);
      expect(redirect(AppRoutes.dashboard), isNull);
      expect(redirect(AppRoutes.milkEntry), isNull);

      await signIn(_staff, permissions: [_milkProductionPermission()]);
      expect(redirect(AppRoutes.milkEntry)?.name, startsWith(AppRoutes.forbidden));
    });

    testWidgets('opening the dashboard as a MilkMan lands on milk entry', (tester) async {
      await signIn(_milkMan);

      GetPage page(String name) => GetPage(
            name: name,
            page: () => Scaffold(body: Text('page:$name')),
            middlewares: [RoutePermissionRegistry.forRoute(name)],
          );

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/start',
          getPages: [
            GetPage(name: '/start', page: () => const Scaffold(body: Text('start'))),
            page(AppRoutes.dashboard),
            page(AppRoutes.milk),
            page(AppRoutes.milkEntry),
          ],
        ),
      );
      await tester.pumpAndSettle();

      Get.offAllNamed(AppRoutes.dashboard);
      await tester.pumpAndSettle();
      expect(find.text('page:${AppRoutes.milkEntry}'), findsOneWidget);
      expect(find.text('page:${AppRoutes.dashboard}'), findsNothing);

      Get.toNamed(AppRoutes.milk);
      await tester.pumpAndSettle();
      expect(find.text('page:${AppRoutes.milk}'), findsNothing);
      expect(find.text('page:${AppRoutes.milkEntry}'), findsOneWidget);
    });
  });

  group('Gaushala list at sign-in', () {
    test('is fetched silently for a MilkMan and announced for everyone else', () async {
      final gaushalaService = Get.find<GaushalaSessionService>();

      await signIn(_milkMan);
      await gaushalaService.initSession(user: _milkMan, isLogin: true);
      expect(apiService.gaushalaFetches, ['silent']);

      apiService.gaushalaFetches.clear();
      await signIn(_admin);
      await gaushalaService.initSession(user: _admin, isLogin: true);
      expect(apiService.gaushalaFetches, ['announced']);
    });

    testWidgets('a denied silent fetch shows no error, unlike a normal fetch', (tester) async {
      await signIn(_milkMan);
      final api = Get.put(ApiService(), tag: 'real');
      api.dio.httpClientAdapter = _AccessDeniedAdapter();

      await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: Text('home'))));
      await tester.pumpAndSettle();

      // Runs the request to completion inside the test's fake clock.
      Future<Object?> errorFrom(Future<Object?> Function() request) async {
        Object? error;
        var done = false;
        request().then<void>(
          (_) {},
          onError: (Object e) {
            error = e;
          },
        ).whenComplete(() => done = true);
        for (var i = 0; i < 20 && !done; i++) {
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(done, isTrue, reason: 'request did not finish');
        await tester.pump(const Duration(milliseconds: 400));
        return error;
      }

      final silentError = await errorFrom(api.getGaushalasSilently);
      expect(silentError, isA<dio.DioException>());
      expect(find.text('Request Failed'), findsNothing);
      expect(find.textContaining('Access denied'), findsNothing);

      await errorFrom(api.getGaushalas);
      expect(find.text('Request Failed'), findsOneWidget);
      expect(find.textContaining('Access denied'), findsOneWidget);

      // Let the error snackbar run out before the test ends.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    });

    test('a denied fetch still leaves the MilkMan on their login gaushala', () async {
      await signIn(_milkMan);
      final api = Get.put(ApiService(), tag: 'real');
      api.dio.httpClientAdapter = _AccessDeniedAdapter();
      Get.delete<GaushalaSessionService>(force: true);
      Get.delete<ApiService>(force: true);
      Get.put<ApiService>(api);
      final gaushalaService = Get.put(GaushalaSessionService());

      await gaushalaService.initSession(user: _milkMan, isLogin: true);

      expect(gaushalaService.selectedGaushalaId, 'g1');
      expect(gaushalaService.selectedGaushalaName, 'ayushka_navsari');
    });
  });

  group('MilkMan data loading', () {
    test('loads only the cow and worker lookups, never lists, summaries or alerts', () async {
      await signIn(_milkMan);
      final controller = Get.put(MilkController());
      await Future<void>.delayed(Duration.zero);

      expect(controller.isEntryOnlyUser, isTrue);
      expect(controller.milkingCows.length, 12);
      expect(controller.activeWorkers.length, 2);
      expect(apiService.calls, unorderedEquals(['Symbol("getCows")', 'Symbol("getWorkers")']));
      expect(milkApi.otherCalls, isEmpty);
    });
  });

  group('MilkEntryScreen', () {
    // Phone sizes from a 320px-wide small phone up, then tablet and desktop.
    const sizes = [
      Size(320, 568),
      Size(360, 640),
      Size(375, 667),
      Size(390, 844),
      Size(414, 896),
      Size(430, 932),
      Size(768, 1024),
      Size(1280, 800),
      Size(1440, 900),
      Size(1920, 1000),
    ];

    void useSize(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
    }

    void resetViewAfterTest(WidgetTester tester) {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }

    Future<void> pumpEntryScreen(WidgetTester tester, Size size) async {
      // Tear the previous app down first so each size starts from a fresh form.
      await tester.pumpWidget(const SizedBox());
      useSize(tester, size);
      Get.delete<MilkController>(force: true);
      Get.put(MilkController());
      await tester.pumpWidget(const GetMaterialApp(home: MilkEntryScreen()));
      await tester.pumpAndSettle();
    }

    testWidgets('shows only the add-milk form: no menu, no back, no cancel', (tester) async {
      resetViewAfterTest(tester);
      await signIn(_milkMan);
      await pumpEntryScreen(tester, const Size(390, 844));

      expect(find.text('Add Milk'), findsOneWidget);
      expect(find.text('ayushka_navsari'), findsOneWidget);
      expect(find.text('Single Cow Entry'), findsOneWidget);
      expect(find.text('Bulk Shift Entry'), findsOneWidget);
      expect(find.text('Morning'), findsOneWidget);
      expect(find.text('Evening'), findsOneWidget);
      expect(find.text('Save Entry'), findsOneWidget);
      expect(find.byTooltip('Sign Out'), findsOneWidget);

      expect(find.text('Cancel'), findsNothing);
      expect(find.byTooltip('Back'), findsNothing);
      expect(find.byTooltip('Close'), findsNothing);
      expect(find.byType(Drawer), findsNothing);
      expect(find.byTooltip('Open navigation menu'), findsNothing);
    });

    testWidgets('single and bulk entry lay out without overflow on every screen size', (tester) async {
      resetViewAfterTest(tester);
      await signIn(_milkMan);

      for (final size in sizes) {
        await pumpEntryScreen(tester, size);
        expect(tester.takeException(), isNull, reason: 'single entry at $size');
        expect(find.text('Save Entry'), findsOneWidget, reason: 'single entry at $size');

        await tester.tap(find.text('Bulk Shift Entry'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'bulk entry at $size');
        expect(find.text('Save Bulk (0)'), findsOneWidget, reason: 'bulk entry at $size');

        // The whole bulk form scrolls, so every cow is reachable even on the
        // shortest phone, where the first row starts below the fold.
        final scrollable = find
            .descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable))
            .first;
        await tester.scrollUntilVisible(find.text('TAG-1'), 100, scrollable: scrollable);
        await tester.scrollUntilVisible(find.text('TAG-12'), 300, scrollable: scrollable);
        expect(tester.takeException(), isNull, reason: 'bulk entry scrolled at $size');
      }
    });

    testWidgets('on desktop web it uses the app shell with a sidebar that offers only Add Milk', (tester) async {
      resetViewAfterTest(tester);
      // Even with rights on other modules, a MilkMan is offered nothing else.
      await signIn(
        _milkMan,
        permissions: [
          _milkProductionPermission(canAdd: true),
          const PermissionItemModel(
            moduleId: 'm-cow',
            moduleCode: PermissionModules.cow,
            moduleName: 'Cow Management',
            subModuleCode: PermissionSubModules.cowList,
            subModuleName: 'Cow Records',
            canView: true,
          ),
        ],
      );
      await pumpEntryScreen(tester, const Size(1440, 900));

      expect(find.byType(WebSidebar), findsOneWidget);
      expect(
        find.descendant(of: find.byType(WebSidebar), matching: find.text('Add Milk')),
        findsOneWidget,
      );
      for (final other in ['Farm Overview', 'Herd & Cattle', 'Milk Production', 'MASTERS', 'Masters']) {
        expect(find.text(other), findsNothing, reason: other);
      }

      expect(find.text('Milk Production Entry'), findsOneWidget);
      expect(find.byType(HeaderUserProfileBadge), findsOneWidget);
      expect(find.text('Single Cow Entry'), findsOneWidget);
      expect(find.text('Save Entry'), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('never shows a raw gaushala id as the gaushala name', (tester) async {
      resetViewAfterTest(tester);
      const rawId = '6b2628a539843b2cf3d59756';
      await signIn(_milkMan);
      // What the session falls back to when the gaushala's name cannot be loaded.
      Get.find<GaushalaSessionService>().selectedGaushala.value =
          const GaushalaModel(id: rawId, gaushalaName: rawId);

      await pumpEntryScreen(tester, const Size(390, 844));
      expect(find.text(rawId), findsNothing);
      expect(find.text('Kanu Bharwad'), findsOneWidget);

      await pumpEntryScreen(tester, const Size(1440, 900));
      expect(find.textContaining(rawId), findsNothing);
    });

    testWidgets('a bulk entry made on a small phone is saved with the chosen shift and worker', (tester) async {
      resetViewAfterTest(tester);
      await signIn(_milkMan);
      await pumpEntryScreen(tester, const Size(320, 568));

      await tester.tap(find.text('Evening'));
      await tester.tap(find.text('Bulk Shift Entry'));
      await tester.pumpAndSettle();

      // Pick the worker on the first cow's row, then type its quantity.
      await tester.scrollUntilVisible(find.text('TAG-1'), 100, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.byType(DropdownButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Suresh').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Qty (L)').first, '7.5');
      await tester.pumpAndSettle();
      expect(find.text('Save Bulk (1)'), findsOneWidget);

      await tester.tap(find.text('Save Bulk (1)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(milkApi.bulkBodies, hasLength(1));
      final body = milkApi.bulkBodies.single;
      expect(body['gaushalaId'], 'g1');
      expect(body['shift'], 'evening');
      final entries = (body['entries'] as List).cast<Map<String, dynamic>>();
      expect(entries, hasLength(1));
      expect(entries.single['cowId'], 'cow-1');
      expect(entries.single['workerId'], 'w-2');
      expect(entries.single['quantity'], 7.5);

      // Saving does not pull lists or summaries a MilkMan cannot see.
      expect(milkApi.otherCalls, isEmpty);

      // Let the success snackbar run out before the test ends.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    });
  });

  group('AddProductionDialog on a phone', () {
    testWidgets('keeps the mode, date and shift controls and its Cancel button', (tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await signIn(_milkMan);
      Get.put(MilkController());

      for (final size in const [Size(320, 568), Size(390, 844)]) {
        await tester.pumpWidget(const SizedBox());
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(const GetMaterialApp(home: AddProductionDialog()));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'at $size');
        expect(find.text('Single Cow Entry'), findsOneWidget, reason: 'at $size');
        expect(find.text('Bulk Shift Entry'), findsOneWidget, reason: 'at $size');
        expect(find.text('Morning'), findsOneWidget, reason: 'at $size');
        expect(find.text('Evening'), findsOneWidget, reason: 'at $size');
        expect(find.text('Cancel'), findsOneWidget, reason: 'at $size');
        expect(find.byTooltip('Back'), findsOneWidget, reason: 'at $size');
      }
    });
  });
}
