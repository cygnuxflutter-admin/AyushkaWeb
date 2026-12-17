import 'package:get/get.dart';
import '../controllers/milk_summary_controller.dart';
import '../services/milk_api_service.dart';

/// Dependency injection binding for Milk Summary Matrix module
class MilkSummaryBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<MilkApiService>()) {
      Get.lazyPut<MilkApiService>(() => MilkApiService(), fenix: true);
    }

    if (!Get.isRegistered<MilkSummaryController>()) {
      Get.lazyPut<MilkSummaryController>(() => MilkSummaryController());
    }
  }
}
