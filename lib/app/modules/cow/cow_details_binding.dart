import 'package:get/get.dart';
import 'cow_details_controller.dart';

class CowDetailsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CowDetailsController>(() => CowDetailsController());
  }
}
