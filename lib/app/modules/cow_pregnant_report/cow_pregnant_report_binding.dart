import 'package:get/get.dart';
import 'cow_pregnant_report_controller.dart';

class CowPregnantReportBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CowPregnantReportController>(
      () => CowPregnantReportController(),
    );
  }
}
