import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ayushka/app/core/values/permission_constants.dart';
import 'package:ayushka/app/data/models/gaushala_model.dart';
import 'package:ayushka/app/data/models/role_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/permission_service.dart';
import 'package:ayushka/app/data/services/session_manager.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/modules/dashboard/widgets/mobile_drawer.dart';
import 'package:ayushka/app/modules/dashboard/widgets/web_sidebar.dart';
import 'package:ayushka/app/modules/role/role_controller.dart';
import 'package:ayushka/app/modules/role/role_screen.dart';
import 'package:ayushka/app/routes/app_routes.dart';
import 'package:ayushka/app/routes/permission_middleware.dart';
import 'package:ayushka/models/permission_model.dart';

dio.DioException _serverError(int status, String message) {
  final options = dio.RequestOptions(path: '/roles');
  return dio.DioException(
    requestOptions: options,
    response: dio.Response(
      requestOptions: options,
      statusCode: status,
      data: {'success': false, 'message': message, 'data': null},
    ),
  );
}

class _MockRoleApiService extends GetxService implements ApiService {
  final List<RoleModel> roles = [
    RoleModel(id: 'r-admin', roleName: 'Admin', createdAt: DateTime.utc(2026, 5, 24, 10, 15)),
    RoleModel(id: 'r-manager', roleName: 'Manager', createdAt: DateTime.utc(2026, 5, 25, 10, 15)),
    RoleModel(id: 'r-super', roleName: 'Super Admin', createdAt: DateTime.utc(2026, 5, 23, 10, 15)),
  ];

  dio.DioException? listError;
  dio.DioException? createError;
  dio.DioException? deleteError;
  int listCalls = 0;
  int _nextId = 1;

  @override
  Future<List<RoleModel>> getRoles() async {
    listCalls++;
    if (listError != null) throw listError!;
    return List.of(roles);
  }

  @override
  Future<RoleModel> createRole(String roleName) async {
    if (createError != null) throw createError!;
    final created = RoleModel(
      id: 'r-new-${_nextId++}',
      roleName: roleName,
      createdAt: DateTime.utc(2026, 6, 1),
    );
    roles.add(created);
    return created;
  }

  @override
  Future<RoleModel> updateRole(String id, String roleName) async {
    final index = roles.indexWhere((r) => r.id == id);
    final updated = roles[index].copyWith(roleName: roleName);
    roles[index] = updated;
    return updated;
  }

  @override
  Future<bool> deleteRole(String id) async {
    if (deleteError != null) throw deleteError!;
    roles.removeWhere((r) => r.id == id);
    return true;
  }

  @override
  Future<List<GaushalaModel>> getGaushalas() async => const [
        GaushalaModel(id: 'g1', gaushalaName: 'ayushka_navsari'),
      ];

  @override
  Future<UserPermissionsResponse> getMyPermissions() async =>
      const UserPermissionsResponse(userId: 'u', role: 'User');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _superAdmin = UserModel(
  id: 'u-super',
  name: 'Platform Owner',
  email: 'owner@ayushka.com',
  role: 'Super Admin',
);
const _admin = UserModel(
  id: 'u-admin',
  name: 'Navsari Head',
  email: 'head@ayushka.com',
  role: 'Admin',
);
const _manager = UserModel(
  id: 'u-manager',
  name: 'Farm Manager',
  email: 'manager@ayushka.com',
  role: 'Manager',
);

PermissionItemModel _rolePermission({
  bool canView = false,
  bool canAdd = false,
  bool canEdit = false,
  bool canDelete = false,
}) {
  return PermissionItemModel(
    moduleId: 'm-role',
    moduleCode: PermissionModules.role,
    moduleName: 'Role Management',
    subModuleCode: PermissionSubModules.roleList,
    subModuleName: 'Role Master',
    canView: canView,
    canAdd: canAdd,
    canEdit: canEdit,
    canDelete: canDelete,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;
  late _MockRoleApiService apiService;
  late PermissionService permissionService;

  setUp(() async {
    Get.reset();
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    storageService = await Get.putAsync(() => StorageService().init());
    // Drops the role list cached by a previous test's controller.
    await SessionManager.clear();
    apiService = Get.put<_MockRoleApiService>(_MockRoleApiService());
    Get.put<ApiService>(apiService);
    permissionService = Get.put(PermissionService());
    Get.put(GaushalaSessionService());
  });

  tearDown(() {
    Get.delete<RoleController>(force: true);
  });

  Future<void> signIn(UserModel user, {List<PermissionItemModel> permissions = const []}) async {
    await storageService.saveUser(user);
    await storageService.saveUserPermissions(permissions, false);
    permissionService.loadFromCache();
  }

  Future<RoleController> loadController() async {
    final controller = Get.put(RoleController());
    await Future<void>.delayed(Duration.zero);
    return controller;
  }

  group('RoleModel', () {
    test('parses the API shape using _id and serializes it back', () {
      final role = RoleModel.fromJson({
        '_id': '6650f1a2b3c4d5e6f7a8b9c0',
        'roleName': 'Manager',
        'createdAt': '2026-05-24T10:15:30.000Z',
        'updatedAt': '2026-05-24T10:15:30.000Z',
        '__v': 0,
      });

      expect(role.id, '6650f1a2b3c4d5e6f7a8b9c0');
      expect(role.roleName, 'Manager');
      expect(role.createdAt, DateTime.utc(2026, 5, 24, 10, 15, 30));

      final json = role.toJson();
      expect(json['_id'], '6650f1a2b3c4d5e6f7a8b9c0');
      expect(json['roleName'], 'Manager');
      expect(json['createdAt'], '2026-05-24T10:15:30.000Z');
      expect(json['updatedAt'], '2026-05-24T10:15:30.000Z');
    });

    test('role name checks ignore case, spaces, underscores and hyphens', () {
      for (final name in ['Super Admin', 'super_admin', 'SUPERADMIN', 'Super-Admin', ' superAdmin ']) {
        final role = RoleModel(id: 'x', roleName: name);
        expect(role.isSuperAdminRole, isTrue, reason: name);
        expect(role.isAdminRole, isFalse, reason: name);
      }
      for (final name in ['Admin', 'ADMIN', ' admin ', 'A_d-min']) {
        final role = RoleModel(id: 'x', roleName: name);
        expect(role.isAdminRole, isTrue, reason: name);
        expect(role.isSuperAdminRole, isFalse, reason: name);
      }
      expect(const RoleModel(id: 'x', roleName: 'Farm Admin').isAdminRole, isFalse);
      expect(const RoleModel(id: 'x', roleName: 'Manager').isSuperAdminRole, isFalse);
    });
  });

  group('RoleController', () {
    test('Super Admin can list, add, rename and delete, and the list updates each time', () async {
      await signIn(_superAdmin);
      final controller = await loadController();

      expect(controller.roles.map((r) => r.roleName), ['Admin', 'Manager', 'Super Admin']);

      expect(await controller.createRole('  Doctor  '), isTrue);
      expect(controller.roles.map((r) => r.roleName), ['Admin', 'Doctor', 'Manager', 'Super Admin']);

      expect(await controller.updateRole('r-manager', 'Senior Manager'), isTrue);
      expect(controller.roles.map((r) => r.roleName), ['Admin', 'Doctor', 'Senior Manager', 'Super Admin']);

      await controller.deleteRole('r-manager');
      expect(controller.roles.map((r) => r.roleName), ['Admin', 'Doctor', 'Super Admin']);

      // Only the first load hit the list endpoint: no full reload after each change.
      expect(apiService.listCalls, 1);
    });

    test('a rejected delete or create leaves the list untouched', () async {
      await signIn(_superAdmin);
      final controller = await loadController();

      apiService.deleteError = _serverError(409, 'Role is in use by one or more users');
      await controller.deleteRole('r-manager');
      expect(controller.roles.length, 3);
      expect(controller.isLoading.value, isFalse);

      apiService.createError = _serverError(409, 'A record with this value already exists');
      expect(await controller.createRole('Manager'), isFalse);
      expect(controller.roles.length, 3);
      expect(controller.isSubmitting.value, isFalse);
    });

    test('searches by role name only', () async {
      await signIn(_superAdmin);
      final controller = await loadController();

      controller.searchQuery.value = 'ADM';
      expect(controller.filteredRoles.map((r) => r.roleName), ['Admin', 'Super Admin']);

      controller.searchQuery.value = 'r-manager';
      expect(controller.filteredRoles, isEmpty);
    });

    test('a failed load flags the error and retry recovers', () async {
      await signIn(_superAdmin);
      apiService.listError = _serverError(500, 'Internal server error');
      final controller = await loadController();

      expect(controller.roles, isEmpty);
      expect(controller.hasLoadError.value, isTrue);

      apiService.listError = null;
      await controller.retryFetchRoles();
      expect(controller.hasLoadError.value, isFalse);
      expect(controller.roles.length, 3);
    });

    test('Admin manages every role except Super Admin', () async {
      await signIn(_admin);
      final controller = await loadController();
      final byId = {for (final r in apiService.roles) r.id: r};

      expect(controller.canViewRoles, isTrue);
      expect(controller.canAddRole, isTrue);
      expect(controller.canEditRoleItem(byId['r-admin']!), isTrue);
      expect(controller.canDeleteRoleItem(byId['r-admin']!), isTrue);
      expect(controller.canEditRoleItem(byId['r-manager']!), isTrue);
      expect(controller.canEditRoleItem(byId['r-super']!), isFalse);
      expect(controller.canDeleteRoleItem(byId['r-super']!), isFalse);
    });

    test('Super Admin cannot edit or delete the Super Admin role either', () async {
      await signIn(_superAdmin);
      final controller = await loadController();
      final superRole = apiService.roles.firstWhere((r) => r.id == 'r-super');

      expect(controller.canEditRoleItem(superRole), isFalse);
      expect(controller.canDeleteRoleItem(superRole), isFalse);
    });
  });

  group('RoleScreen list', () {
    // Table rows are keyed by role id; role names also appear in the profile badge.
    Finder row(String roleId) => find.byKey(ValueKey(roleId));
    Finder rowText(String roleId, String text) =>
        find.descendant(of: row(roleId), matching: find.text(text));

    Future<void> pumpDesktop(WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      Get.put(RoleController());
      await tester.pumpWidget(const GetMaterialApp(home: RoleScreen()));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the four columns, the rows and per-role actions for a Super Admin', (tester) async {
      await signIn(_superAdmin);
      await pumpDesktop(tester);

      expect(find.text('SR. NO.'), findsOneWidget);
      expect(find.text('ROLE NAME'), findsOneWidget);
      expect(find.text('CREATED ON'), findsOneWidget);
      expect(find.text('ACTIONS'), findsOneWidget);
      expect(find.text('SYSTEM ID'), findsNothing);

      expect(rowText('r-admin', 'Admin'), findsOneWidget);
      expect(rowText('r-admin', '1'), findsOneWidget);
      expect(rowText('r-manager', 'Manager'), findsOneWidget);
      expect(rowText('r-manager', '2'), findsOneWidget);
      expect(rowText('r-super', 'Super Admin'), findsOneWidget);
      expect(rowText('r-super', '3'), findsOneWidget);
      expect(find.text('Add Role'), findsOneWidget);

      // Admin and Manager are editable and deletable; Super Admin never is.
      for (final id in ['r-admin', 'r-manager']) {
        expect(find.descendant(of: row(id), matching: find.byTooltip('Edit Role')), findsOneWidget);
        expect(find.descendant(of: row(id), matching: find.byTooltip('Delete Role')), findsOneWidget);
      }
      expect(find.descendant(of: row('r-super'), matching: find.byType(IconButton)), findsNothing);
    });

    testWidgets('search filters by name and an unmatched search shows "No roles found"', (tester) async {
      await signIn(_superAdmin);
      await pumpDesktop(tester);

      await tester.enterText(find.byType(TextField), 'mana');
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      expect(row('r-manager'), findsOneWidget);
      expect(row('r-admin'), findsNothing);
      expect(row('r-super'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      expect(find.text('No roles found'), findsOneWidget);
    });

    testWidgets('shows "No roles found" when the API returns an empty list', (tester) async {
      await signIn(_superAdmin);
      apiService.roles.clear();
      await pumpDesktop(tester);

      expect(find.text('No roles found'), findsOneWidget);
      expect(find.text('ROLE NAME'), findsNothing);
    });

    testWidgets('shows the error with Retry, and Retry loads the list', (tester) async {
      await signIn(_superAdmin);
      apiService.listError = _serverError(500, 'Internal server error');
      await pumpDesktop(tester);

      expect(find.text('Unable to load roles'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('No roles found'), findsNothing);

      apiService.listError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsNothing);
      expect(row('r-manager'), findsOneWidget);
    });

    testWidgets('confirming delete removes the row without reloading the list', (tester) async {
      await signIn(_superAdmin);
      await pumpDesktop(tester);

      // Rows are Admin, Manager, Super Admin; the second delete button is Manager's.
      await tester.tap(find.byTooltip('Delete Role').at(1));
      await tester.pumpAndSettle();
      expect(find.textContaining('delete the role "Manager"'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(row('r-manager'), findsNothing);
      expect(row('r-admin'), findsOneWidget);
      expect(apiService.listCalls, 1);

      // Let the success snackbar run out before the test ends.
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('a non-admin is sent to the dashboard without loading roles, even with full permission', (tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      await signIn(
        _manager,
        permissions: [_rolePermission(canView: true, canAdd: true, canEdit: true, canDelete: true)],
      );
      final controller = Get.put(RoleController());

      await tester.pumpWidget(
        GetMaterialApp(
          home: const RoleScreen(),
          getPages: [
            GetPage(
              name: AppRoutes.dashboard,
              page: () => const Scaffold(body: Text('dashboard-page')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.canViewRoles, isFalse);
      expect(find.text('dashboard-page'), findsOneWidget);
      expect(find.byType(RoleScreen), findsNothing);
      expect(apiService.listCalls, 0);

      // Let the "Access Restricted" snackbar run out before the test ends.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    });
  });

  group('Roles menu visibility', () {
    // Tall enough that the lazily built menu lists reach the Masters section.
    void useTallView(WidgetTester tester) {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
    }

    Future<void> pumpSidebar(WidgetTester tester, UserModel user) async {
      await tester.pumpWidget(
        GetMaterialApp(
          // A fresh key per user so the sidebar is rebuilt from scratch.
          key: ValueKey('sidebar-${user.id}'),
          home: Scaffold(
            body: Row(
              children: [
                WebSidebar(
                  isCollapsed: false,
                  onToggle: () {},
                  currentUser: user,
                  onLogout: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> pumpDrawer(WidgetTester tester, UserModel user) async {
      await tester.pumpWidget(
        GetMaterialApp(
          key: ValueKey('drawer-${user.id}'),
          home: Scaffold(
            drawer: MobileDrawer(currentUser: user, onLogout: () {}),
            body: const Center(child: Text('Test')),
          ),
        ),
      );
      tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      await tester.pumpAndSettle();
    }

    testWidgets('Super Admin and Admin always see Roles in the sidebar and the drawer', (tester) async {
      useTallView(tester);
      for (final user in [_superAdmin, _admin]) {
        await signIn(user);
        await pumpSidebar(tester, user);
        expect(find.text('Roles'), findsOneWidget, reason: 'sidebar for ${user.role}');

        await pumpDrawer(tester, user);
        expect(find.text('Roles'), findsOneWidget, reason: 'drawer for ${user.role}');
      }
    });

    testWidgets('a non-admin never sees the Masters section, even with full ROLE_LIST permission', (tester) async {
      useTallView(tester);
      const plainUser = UserModel(
        id: 'u-user',
        name: 'Field Staff',
        email: 'staff@ayushka.com',
        role: 'User',
      );

      for (final user in [plainUser, _manager]) {
        await signIn(
          user,
          permissions: [_rolePermission(canView: true, canAdd: true, canEdit: true, canDelete: true)],
        );

        await pumpSidebar(tester, user);
        expect(find.text('Farm Overview'), findsOneWidget, reason: 'sidebar for ${user.role}');
        expect(find.text('MASTERS'), findsNothing, reason: 'sidebar for ${user.role}');
        expect(find.text('Masters'), findsNothing, reason: 'sidebar for ${user.role}');
        expect(find.text('Roles'), findsNothing, reason: 'sidebar for ${user.role}');

        await pumpDrawer(tester, user);
        expect(find.text('Farm Overview'), findsOneWidget, reason: 'drawer for ${user.role}');
        expect(find.text('MASTER CATALOGS'), findsNothing, reason: 'drawer for ${user.role}');
        expect(find.text('Roles'), findsNothing, reason: 'drawer for ${user.role}');
      }
    });
  });

  group('/roles route guard', () {
    RouteSettings? redirect() =>
        RoutePermissionRegistry.forRoute(AppRoutes.roles).redirect(AppRoutes.roles);

    test('lets Super Admin and Admin through', () async {
      await storageService.saveToken('token');
      for (final user in [_superAdmin, _admin]) {
        await signIn(user);
        expect(redirect(), isNull, reason: user.role);
      }
    });

    test('blocks every non-admin, even with full ROLE_LIST permission', () async {
      await storageService.saveToken('token');

      await signIn(
        _manager,
        permissions: [_rolePermission(canView: true, canAdd: true, canEdit: true, canDelete: true)],
      );
      expect(redirect()?.name, startsWith(AppRoutes.forbidden));

      await signIn(_manager);
      expect(redirect()?.name, startsWith(AppRoutes.forbidden));
    });

    testWidgets('opening /roles as a non-admin lands on the forbidden page', (tester) async {
      await storageService.saveToken('token');
      await signIn(
        _manager,
        permissions: [_rolePermission(canView: true, canAdd: true, canEdit: true, canDelete: true)],
      );

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/home',
          getPages: [
            GetPage(name: '/home', page: () => const Scaffold(body: Text('home-page'))),
            GetPage(
              name: AppRoutes.roles,
              page: () => const Scaffold(body: Text('roles-page')),
              middlewares: [RoutePermissionRegistry.forRoute(AppRoutes.roles)],
            ),
            GetPage(
              name: AppRoutes.forbidden,
              page: () => const Scaffold(body: Text('forbidden-page')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('home-page'), findsOneWidget);

      Get.toNamed(AppRoutes.roles);
      await tester.pumpAndSettle();

      expect(find.text('forbidden-page'), findsOneWidget);
      expect(find.text('roles-page'), findsNothing);
    });

    test('sends a signed-out visitor to the login screen', () {
      expect(redirect()?.name, AppRoutes.auth);
    });
  });
}
