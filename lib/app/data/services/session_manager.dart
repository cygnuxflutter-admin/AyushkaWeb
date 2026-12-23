import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../routes/app_routes.dart';
import 'gaushala_session_service.dart';
import 'storage_service.dart';

/// Single place that ends a user session, so every sign-out path (any screen,
/// or an expired token) leaves nothing behind for the next user.
class SessionManager {
  SessionManager._();

  static final Map<String, VoidCallback> _cacheCleaners = {};

  /// Registers how to clear data that outlives its screen. Registering the
  /// same [key] again replaces the previous callback.
  static void registerCache(String key, VoidCallback clear) {
    _cacheCleaners[key] = clear;
  }

  /// Clears credentials, permissions, gaushala data and cached records.
  /// Device preferences (theme, remembered username) are kept.
  static Future<void> clear() async {
    for (final clearCache in _cacheCleaners.values) {
      clearCache();
    }
    final storage = Get.find<StorageService>();
    // removeToken also removes the refresh token and the permissions.
    await Future.wait([
      storage.removeToken(),
      storage.removeUser(),
      storage.removeSelectedGaushalaId(),
    ]);
    if (Get.isRegistered<GaushalaSessionService>()) {
      Get.find<GaushalaSessionService>().clearSession();
    }
  }

  static Future<void> logout() async {
    await clear();
    Get.offAllNamed(AppRoutes.auth);
  }
}
