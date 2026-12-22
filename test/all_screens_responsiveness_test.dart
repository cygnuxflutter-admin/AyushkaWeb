import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ayushka/app/core/widgets/header_user_profile_badge.dart';
import 'package:ayushka/app/core/widgets/logout_confirmation_dialog.dart';
import 'package:ayushka/app/data/models/dashboard_alerts_model.dart';
import 'package:ayushka/app/data/models/medical_item_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/modules/dashboard/widgets/administer_dose_quick_dialog.dart';
import 'package:ayushka/app/modules/dashboard/dashboard_controller.dart';
import 'package:ayushka/app/modules/dashboard/widgets/dashboard_farm_telemetry_card.dart';
import 'package:ayushka/app/modules/dashboard/widgets/dashboard_kpi_strip.dart';
import 'package:ayushka/app/modules/dashboard/widgets/quick_feed_inward_dialog.dart';
import 'package:ayushka/app/modules/dashboard/widgets/quick_medical_inward_dialog.dart';
import 'package:ayushka/app/modules/medical_stock/dialogs/outward_success_dialog.dart';
import 'package:ayushka/app/modules/medical_stock/dialogs/transaction_details_dialog.dart';
import 'package:ayushka/modules/milk/controllers/milk_summary_controller.dart';
import 'package:ayushka/modules/milk/views/widgets/milk_matrix_metric_cards.dart';

class _FakeDashboardController extends GetxController implements DashboardController {
  @override
  final RxInt registeredCattleCount = 45.obs;
  @override
  final RxInt femaleCattleCount = 35.obs;
  @override
  final RxInt maleCattleCount = 10.obs;
  @override
  final RxDouble todayMilkProduced = 142.5.obs;
  @override
  final RxDouble todayMorningProduced = 82.0.obs;
  @override
  final RxDouble todayEveningProduced = 60.5.obs;
  @override
  final RxDouble fridgeMilkAvailable = 48.0.obs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMilkSummaryController extends GetxController implements MilkSummaryController {
  @override
  final RxBool isLoading = false.obs;
  @override
  final RxBool isExporting = false.obs;
  @override
  final RxString searchQuery = ''.obs;
  final RxInt _dummy = 0.obs;
  @override
  double get totalProductionLiters {
    _dummy.value;
    return 1245.5;
  }
  @override
  int get activeCowCount => 42;
  @override
  double get dailyAverageProduction => 178.0;
  @override
  bool get hasVarianceComparison => true;
  @override
  double get dayOverDayVariance => 14.5;
  @override
  String get dayOverDayVarianceFormatted => '+14.5 L (+8.8%)';
  @override
  String get peakProductionDay => '18 Dec (192.0 L)';
  @override
  String get dateRangeDisplay => '12 Dec - 18 Dec';
  @override
  String get latestDateDisplay => '18 Dec';
  @override
  String get previousDateDisplay => '17 Dec';
  @override
  double get todayTotalYield => 180.0;
  @override
  double get yesterdayTotalYield => 165.5;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const screenSizes = <String, Size>{
    'Small Mobile (320x568)': Size(320, 568),
    'Standard Mobile (375x812)': Size(375, 812),
    'Landscape Mobile (667x375)': Size(667, 375),
    'Tablet Portrait (768x1024)': Size(768, 1024),
    'Tablet Landscape / iPad (1024x768)': Size(1024, 768),
    'Small Desktop / Web (1101x800)': Size(1101, 800),
    'Large Desktop / Web (1440x900)': Size(1440, 900),
  };

  group('Comprehensive Multi-Breakpoint Responsiveness & Overflow Tests', () {
    testWidgets('HeaderUserProfileBadge handles long names without overflow', (WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final longUser = UserModel(
        id: 'u1',
        name: 'Shri Gaupalak Super Administrator Manager Of Ayushka Gaushala',
        email: 'admin@ayushka.org',
        role: 'Super Admin',
      );

      for (final entry in screenSizes.entries) {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: HeaderUserProfileBadge(user: longUser),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'HeaderUserProfileBadge overflowed on ${entry.key}');
      }
    });

    testWidgets('LogoutConfirmationDialog renders without overflow across all sizes & landscape', (WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final user = UserModel(
        id: 'u1',
        name: 'Gaupalak Admin',
        email: 'admin@ayushka.org',
        role: 'Super Admin',
      );

      for (final entry in screenSizes.entries) {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LogoutConfirmationDialog(
                currentUser: user,
                onConfirm: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'LogoutConfirmationDialog overflowed on ${entry.key}');
      }
    });

    testWidgets('DashboardKpiStrip renders without overflow across mobile, tablet, and desktop', (WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final counts = DashboardAlertCounts(
        treatmentDueDoses: 4,
        criticalCases: 1,
        milkVariances: 3,
        lowMedicalStock: 2,
        expiringMedicines: 1,
        lowFeedStock: 2,
        activeHeats: 2,
        pendingPDChecks: 3,
      );

      for (final entry in screenSizes.entries) {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: DashboardKpiStrip(
                    counts: counts,
                    selectedTabIndex: 0,
                    onTabSelected: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'DashboardKpiStrip overflowed on ${entry.key}');
      }
    });

    testWidgets('QuickFeedInwardDialog, QuickMedicalInwardDialog, AdministerDoseQuickDialog render without overflow', (WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final feedAlert = FeedStockAlertItem(
        itemId: 'f1',
        itemName: 'Green Napier Grass Fodder',
        category: 'Green Fodder',
        currentStock: 120,
        minStockAlert: 500,
        unit: 'KG',
      );

      final medAlert = MedicalLowStockAlertItem(
        itemId: 'm1',
        itemName: 'Oxytetracycline Injection 100ml',
        category: 'Antibiotic',
        totalStock: 2,
        minStockAlert: 10,
        unit: 'VIAL',
      );

      final treatmentAlert = TreatmentAlertItem(
        treatmentId: 't1',
        cowTag: 'AYU-001',
        calfName: 'Gauri',
        shedNumber: 'Shed A',
        diseaseName: 'Mastitis',
        dueDoseNumber: 2,
        totalDoses: 5,
        status: 'ACTIVE',
        severity: 'CRITICAL',
      );

      for (final entry in screenSizes.entries) {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: QuickFeedInwardDialog(
                alert: feedAlert,
                onConfirm: ({required itemId, required quantity, required unit, required reason}) async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'QuickFeedInwardDialog overflowed on ${entry.key}');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: QuickMedicalInwardDialog(
                lowStockItem: medAlert,
                onConfirm: ({required itemId, required batchNumber, required expiryDate, required quantity}) async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'QuickMedicalInwardDialog overflowed on ${entry.key}');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AdministerDoseQuickDialog(
                alert: treatmentAlert,
                onConfirm: ({required treatmentId, required doseNumber, required administeredBy, required administeredDate, required notes}) async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'AdministerDoseQuickDialog overflowed on ${entry.key}');
      }
    });

    testWidgets('OutwardSuccessDialog & TransactionDetailsDialog handle long names across all sizes', (WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final txn = MedicalTransactionModel(
        id: 'tx1',
        itemId: 'm1',
        itemName: 'Long Acting Oxytetracycline Broad Spectrum Veterinary Injection',
        type: 'OUTWARD',
        quantity: 5,
        unit: 'VIAL',
        reason: 'TREATMENT_DISPENSE',
        cowTagId: 'AYU-042',
        doctorName: 'Dr. Rameshwar',
        transactionDate: DateTime(2026, 12, 19, 10, 30),
      );

      final response = MedicalStockOutwardResponse(
        transaction: txn,
        deductedBatches: [
          MedicalBatchDeductionModel(
            batchId: 'b1',
            batchNumber: 'BATCH-2026-001',
            quantity: 5,
            expiryDate: DateTime(2027, 6, 1),
          ),
        ],
        lowStockAlert: true,
      );

      for (final entry in screenSizes.entries) {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OutwardSuccessDialog(response: response),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: 'OutwardSuccessDialog overflowed on ${entry.key}');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TransactionDetailsDialog(transaction: txn),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'TransactionDetailsDialog overflowed on ${entry.key}');
      }
    });

    testWidgets('MilkMatrixMetricCards renders without overflow across all breakpoints', (WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = _FakeMilkSummaryController();

      for (final entry in screenSizes.entries) {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: MilkMatrixMetricCards(controller: controller),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'MilkMatrixMetricCards overflowed on ${entry.key}');
      }
    });

    testWidgets('DashboardFarmTelemetryCard renders without overflow on narrow desktop columns (220px - 320px)', (WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = _FakeDashboardController();

      for (final cardWidth in [220.0, 260.0, 300.0, 360.0]) {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: cardWidth,
                  child: DashboardFarmTelemetryCard(controller: controller),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'DashboardFarmTelemetryCard overflowed at width $cardWidth');
      }
    });
  });
}
