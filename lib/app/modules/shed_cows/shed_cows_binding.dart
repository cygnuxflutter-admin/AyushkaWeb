import 'package:get/get.dart';
import 'shed_cows_controller.dart';

/// Dependency injection binding for the Shed-to-Cows module.
class ShedCowsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ShedCowsController>(() => ShedCowsController());
  }
}
