import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ayushka/app/data/models/notification_model.dart';
import 'package:ayushka/app/data/models/gaushala_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/modules/notification/notification_controller.dart';
import 'package:ayushka/app/modules/notification/notification_screen.dart';
import 'package:ayushka/app/modules/notification/widgets/notification_bell_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;
  late GaushalaSessionService gaushalaSessionService;

  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    await SharedPreferences.getInstance();
    storageService = StorageService();
    await storageService.init();
    Get.put<StorageService>(storageService);

    Get.put<ApiService>(ApiService());

    gaushalaSessionService = GaushalaSessionService();
    gaushalaSessionService.selectedGaushala.value = const GaushalaModel(id: 'test-g-1', gaushalaName: 'Test Gaushala');
    Get.put<GaushalaSessionService>(gaushalaSessionService);
  });

  tearDown(() {
    Get.reset();
  });

  group('Notification & System Warning Isolation Tests', () {
    test('totalUnreadCount reflects DB notifications and suppresses static farm warnings on app open', () {
      final controller = Get.put(NotificationController());

      // Initial state - clean on app open
      expect(controller.unreadCount.value, 0);
      expect(controller.totalUnreadCount, 0);

      // Set DB notification unread count from API
      controller.unreadCount.value = 2;
      expect(controller.totalUnreadCount, 2);

      // Deprecated sync farm warnings should not inject fake unread alerts into bell badge
      final sampleWarnings = [
        const NotificationModel(
          id: 'warn_treatment_1',
          title: '⚠️ Due Dose: Cow #101',
          message: 'Mastitis • Dose 2/3 scheduled',
          type: 'TREATMENT_WARNING',
          treatmentId: 'treat-1',
          cowTagId: '101',
        ),
      ];

      controller.syncFarmWarnings(sampleWarnings);

      // Badge must stay at real DB unread count (2), not inflated by static warnings
      expect(controller.totalUnreadCount, 2);
    });

    test('Filter modes correctly segment warnings and system notifications', () {
      final controller = Get.put(NotificationController());

      controller.notifications.assignAll([
        const NotificationModel(
          id: 'sys-notif-1',
          title: 'System Update',
          message: 'System maintenance scheduled',
          isRead: true,
        ),
        const NotificationModel(
          id: 'warn-notif-1',
          title: '⚠️ Milk Drop: Cow #204',
          message: 'Yield dropped by 20%',
          type: 'MILK_WARNING',
          isRead: false,
        ),
      ]);

      // ALL mode
      controller.setFilterMode('ALL');
      expect(controller.displayedNotifications.length, 2);

      // WARNINGS mode
      controller.setFilterMode('WARNINGS');
      expect(controller.displayedNotifications.length, 1);
      expect(controller.displayedNotifications.first.id, 'warn-notif-1');

      // UNREAD mode
      controller.setFilterMode('UNREAD');
      expect(controller.displayedNotifications.length, 1);
      expect(controller.displayedNotifications.first.id, 'warn-notif-1');
    });

    test('markAllAsRead sets totalUnreadCount to 0', () async {
      final controller = Get.put(NotificationController());

      controller.notifications.assignAll([
        const NotificationModel(
          id: 'notif-1',
          title: '⚠️ Low Feed Stock',
          message: 'Green Fodder is below min threshold',
          type: 'FEED_WARNING',
          isRead: false,
        ),
      ]);
      controller.unreadCount.value = 1;
      expect(controller.totalUnreadCount, 1);

      await controller.markAllAsRead();
      expect(controller.unreadCount.value, 0);
      expect(controller.totalUnreadCount, 0);
      expect(controller.unreadWarningsCount, 0);
    });

    testWidgets('NotificationBellWidget renders server unread badge correctly', (WidgetTester tester) async {
      final controller = Get.put(NotificationController());
      controller.unreadCount.value = 2;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(56),
              child: Row(
                children: [
                  NotificationBellWidget(),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify notification badge renders '2'
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('NotificationScreen renders without overflow across mobile screen widths (320px - 414px)', (WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = Get.put(NotificationController());
      controller.unreadCount.value = 3;
      controller.notifications.assignAll([
        const NotificationModel(
          id: 'warn-1',
          title: '⚠️ Due Dose: Cow #JARSHI001',
          message: 'Today is Dose 2 of 5 for Cow #JARSHI001 (Subclinical Mastitis).',
          type: 'TREATMENT_WARNING',
          cowTagId: 'JARSHI001',
        ),
        const NotificationModel(
          id: 'warn-2',
          title: '⚠️ Milk Drop: Cow #JARSHI002',
          message: 'Cow #JARSHI002 produced 22L in evening shift, which is a 18% drop.',
          type: 'MILK_WARNING',
          cowTagId: 'JARSHI002',
        ),
        const NotificationModel(
          id: 'warn-3',
          title: '⚠️ Low Feed Stock: Dry Fodder',
          message: 'Stock is 45.0 KG (Reorder level: 500.0)',
          type: 'FEED_WARNING',
        ),
      ]);

      const testWidths = [320.0, 360.0, 375.0, 390.0, 414.0];

      for (final width in testWidths) {
        tester.view.physicalSize = Size(width, 800.0);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          const GetMaterialApp(
            home: NotificationScreen(),
          ),
        );

        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'RenderFlex overflow occurred at width $width');
        expect(find.text('Notifications'), findsOneWidget);
        expect(find.text('All Alerts'), findsOneWidget);
        expect(find.text('Warnings'), findsOneWidget);
        expect(find.text('Unread Only'), findsOneWidget);
      }
    });
  });
}
