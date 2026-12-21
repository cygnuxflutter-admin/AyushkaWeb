import 'package:get/get.dart';
import 'cow_reproduction_report_controller.dart';

class CowReproductionReportBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CowReproductionReportController>(
      () => CowReproductionReportController(),
    );
  }
}
