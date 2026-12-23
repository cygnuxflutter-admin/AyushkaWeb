import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ayushka/app/core/utils/date_parser.dart';
import 'package:ayushka/app/data/models/feed_stock_transaction_model.dart';
import 'package:ayushka/app/data/models/gaushala_model.dart';
import 'package:ayushka/app/data/models/medical_item_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/data/models/worker_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/permission_service.dart';
import 'package:ayushka/app/data/services/session_manager.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/modules/milk/controllers/milk_controller.dart';

class _FakeApi extends GetxService implements ApiService {
  bool failGaushalas = false;

  @override
  Future<List<GaushalaModel>> getGaushalas() async {
    if (failGaushalas) throw Exception('offline');
    return const [
      GaushalaModel(id: 'g1', gaushalaName: 'navsari'),
      GaushalaModel(id: 'g2', gaushalaName: 'surat'),
    ];
  }

  // Everything else fails, including getMyPermissions.
  @override
  dynamic noSuchMethod(Invocation invocation) => throw Exception('offline');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Milk variance default month', () {
    test('January rolls back to December of the previous year', () {
      final d = MilkController.previousMonth(DateTime(2027, 1, 31));
      expect((d.year, d.month), (2026, 12));
    });

    test('other months stay in the same year, even on the 31st', () {
      final d = MilkController.previousMonth(DateTime(2026, 3, 31));
      expect((d.year, d.month), (2026, 2));
    });
  });

  // Offset-dependent: run with TZ=Asia/Kolkata to reproduce the original bug.
  group('API dates', () {
    test('parseApiDate returns local time and tolerates bad input', () {
      final d = parseApiDate('2026-01-09T18:30:00.000Z')!;
      expect(d.isUtc, isFalse);
      expect(d.isAtSameMomentAs(DateTime.utc(2026, 1, 9, 18, 30)), isTrue);
      expect(parseApiDate(null), isNull);
      expect(parseApiDate('nope'), isNull);
    });

    test('a picked worker date survives a round trip', () {
      final picked = DateTime(2026, 1, 10);
      final sent = picked.toUtc().toIso8601String();
      final worker = WorkerModel.fromJson({'_id': 'w', 'joiningDate': sent, 'leavingDate': sent});
      expect(worker.joiningDate, picked);
      expect(worker.leavingDate, picked);
    });

    test('feed and medicine transaction times survive a round trip', () {
      final at = DateTime(2026, 1, 10, 9, 30);
      final feed = FeedStockTransactionModel.fromJson({'transactionDate': at.toUtc().toIso8601String()});
      expect(feed.transactionDate, at);

      final sent = MedicalStockInwardRequest(
        gaushalaId: 'g1',
        itemId: 'i1',
        reason: 'PURCHASE',
        supplierOrDonorName: '',
        billOrReceiptNo: '',
        transactionDate: at,
        batches: const [],
      ).toJson();
      expect(sent['transactionDate'], endsWith('Z'));
      expect(MedicalTransactionModel.fromJson(sent).transactionDate, at);
    });
  });

  group('Session cleanup', () {
    late StorageService storage;
    late _FakeApi api;
    late PermissionService permissions;
    late GaushalaSessionService gaushalas;

    const admin = UserModel(id: 'a', name: 'A', email: 'a@x.com', role: 'Superadmin', gaushalaId: 'g1');
    const staff = UserModel(id: 'b', name: 'B', email: 'b@x.com', role: 'Staff');

    setUp(() async {
      Get.reset();
      SharedPreferences.setMockInitialValues({});
      storage = await Get.putAsync(() => StorageService().init());
      api = _FakeApi();
      Get.put<ApiService>(api);
      permissions = Get.put(PermissionService());
      gaushalas = Get.put(GaushalaSessionService());

      await storage.saveToken('t');
      await storage.saveRefreshToken('r');
      await storage.saveUser(admin);
      await storage.saveUserId('admin-login');
      await permissions.initPermissions();
      await gaushalas.initSession(user: admin, isLogin: true);
    });

    test('clears credentials and caches without notifying screens, keeps remembered username', () async {
      var cacheCleared = false;
      var notified = 0;
      SessionManager.registerCache('test', () => cacheCleared = true);
      final worker = ever(gaushalas.selectedGaushala, (_) => notified++);

      await SessionManager.clear();

      expect(storage.hasToken, isFalse);
      expect(storage.hasRefreshToken, isFalse);
      expect(storage.getUser(), isNull);
      expect(storage.getSelectedGaushalaId(), isNull);
      expect(gaushalas.gaushalas, isEmpty);
      expect(cacheCleared, isTrue);
      expect(notified, 0);
      expect(storage.getSavedUserId(), 'admin-login');
      worker.dispose();
    });

    test('next user inherits neither admin rights nor gaushala when requests fail', () async {
      expect(permissions.isAdmin, isTrue);
      expect(gaushalas.selectedGaushala.value?.id, 'g1');

      await SessionManager.clear();
      api.failGaushalas = true;
      await storage.saveToken('t2');
      await storage.saveUser(staff);
      await gaushalas.initSession(user: staff, isLogin: true);
      await permissions.initPermissions();

      expect(permissions.isAdmin, isFalse);
      expect(gaushalas.selectedGaushala.value, isNull);
      expect(gaushalas.gaushalas, isEmpty);
    });
  });
}
