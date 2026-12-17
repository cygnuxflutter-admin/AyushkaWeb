import 'package:get/get.dart';
import 'notification_controller.dart';

/// Dependency injection binding for the Notifications Screen
class NotificationBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<NotificationController>()) {
      Get.put(NotificationController(), permanent: true);
    }
  }
}
