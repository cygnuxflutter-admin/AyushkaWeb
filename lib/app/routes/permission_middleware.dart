import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../models/permission_model.dart';
import '../core/values/permission_constants.dart';
import '../data/services/permission_service.dart';
import '../data/services/storage_service.dart';
import 'app_routes.dart';

/// Route guard middleware verifying user authentication and granular
/// Module & Sub-Module permissions for route destinations in Flutter Web.
class PermissionGuardMiddleware extends GetMiddleware {
  final String? requiredModule;
  final String? requiredSubModule;
  final PermissionAction requiredAction;
  final bool adminOnly;
  final bool superAdminOnly;

  PermissionGuardMiddleware({
    this.requiredModule,
    this.requiredSubModule,
    this.requiredAction = PermissionAction.view,
    this.adminOnly = false,
    this.superAdminOnly = false,
    int? priority,
  }) : super(priority: priority ?? 1);

  @override
  RouteSettings? redirect(String? route) {
    // 1. Authenticated check
    if (!Get.isRegistered<StorageService>()) {
      return null;
    }
    final storageService = Get.find<StorageService>();
    if (!storageService.hasToken) {
      return const RouteSettings(name: AppRoutes.auth);
    }

    final storageUser = storageService.getUser();

    // MilkMan users only record milk: every other route sends them to the entry screen
    if (storageUser?.isMilkMan ?? false) {
      final path = (route ?? '').split('?').first;
      if (path == AppRoutes.milkEntry) {
        return null;
      }
      return const RouteSettings(name: AppRoutes.milkEntry);
    }

    final permService = Get.isRegistered<PermissionService>() ? Get.find<PermissionService>() : null;
    final bool isSuperAdmin = (storageUser?.isSuperAdmin ?? false) || (permService?.isSuperAdmin ?? false);
    final bool isAdmin = isSuperAdmin || (storageUser?.isAdmin ?? false) || (permService?.isAdmin ?? false);

    // SuperAdmin only route check
    if (superAdminOnly) {
      if (!isSuperAdmin) {
        return RouteSettings(
          name: '${AppRoutes.forbidden}?route=${Uri.encodeComponent(route ?? '')}',
        );
      }
      return null;
    }

    // Admins bypass normal module permission restrictions
    if (isAdmin) {
      return null;
    }

    if (adminOnly) {
      if (!isAdmin) {
        return RouteSettings(
          name: '${AppRoutes.forbidden}?route=${Uri.encodeComponent(route ?? '')}',
        );
      }
      return null;
    }

    // 2. Permission check
    if (permService == null) {
      return null;
    }
    final permissionService = permService;

    if (requiredModule != null && requiredSubModule != null) {
      final allowed = permissionService.hasPermission(
        module: requiredModule!,
        subModule: requiredSubModule!,
        action: requiredAction,
      );

      if (!allowed) {
        return RouteSettings(
          name: '${AppRoutes.forbidden}?route=${Uri.encodeComponent(route ?? '')}',
        );
      }
    }

    return null;
  }
}

/// Helper mapping standard AppRoutes to their corresponding permission requirements
class RoutePermissionRegistry {
  RoutePermissionRegistry._();

  static PermissionGuardMiddleware forRoute(String route) {
    switch (route) {
      case AppRoutes.cows:
      case AppRoutes.cowReproductionReport:
      case AppRoutes.cowDetails:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.cow,
          requiredSubModule: PermissionSubModules.cowList,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.addCow:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.cow,
          requiredSubModule: PermissionSubModules.cowList,
          requiredAction: PermissionAction.add,
        );
      case AppRoutes.editCow:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.cow,
          requiredSubModule: PermissionSubModules.cowList,
          requiredAction: PermissionAction.edit,
        );
      case AppRoutes.sheds:
      case AppRoutes.shedCows:
      case AppRoutes.shedCowList:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.shed,
          requiredSubModule: PermissionSubModules.shedList,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.gaushalas:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.gaushala,
          requiredSubModule: PermissionSubModules.gaushalaList,
          requiredAction: PermissionAction.view,
          superAdminOnly: true,
        );
      case AppRoutes.roles:
        // Role Master is for Admin & Super Admin only, like the rest of the Masters menu.
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.role,
          requiredSubModule: PermissionSubModules.roleList,
          requiredAction: PermissionAction.view,
          adminOnly: true,
        );
      case AppRoutes.users:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.user,
          requiredSubModule: PermissionSubModules.userList,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.userPermissions:
      case AppRoutes.moduleManagement:
        return PermissionGuardMiddleware(
          adminOnly: true,
        );
      case AppRoutes.breeds:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.breedType,
          requiredSubModule: PermissionSubModules.breedTypeList,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.types:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.type,
          requiredSubModule: PermissionSubModules.typeList,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.feedItems:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.feedStock,
          requiredSubModule: PermissionSubModules.feedItems,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.feedTransactions:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.feedStock,
          requiredSubModule: PermissionSubModules.stockTransaction,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.medicalStock:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.medicalStock,
          requiredSubModule: PermissionSubModules.medicalItems,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.treatments:
      case AppRoutes.treatmentDetails:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.treatment,
          requiredSubModule: PermissionSubModules.treatmentList,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.workers:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.workerMgmt,
          requiredSubModule: PermissionSubModules.workerList,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.departments:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.workerMgmt,
          requiredSubModule: PermissionSubModules.departmentList,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.milk:
      case AppRoutes.milkSummary:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.milkMgmt,
          requiredSubModule: PermissionSubModules.milkProduction,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.milkEntry:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.milkMgmt,
          requiredSubModule: PermissionSubModules.milkProduction,
          requiredAction: PermissionAction.add,
        );
      case AppRoutes.heats:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.cowHeat,
          requiredSubModule: PermissionSubModules.heatList,
          requiredAction: PermissionAction.view,
        );
      case AppRoutes.matings:
        return PermissionGuardMiddleware(
          requiredModule: PermissionModules.cowMating,
          requiredSubModule: PermissionSubModules.matingList,
          requiredAction: PermissionAction.view,
        );
      default:
        return PermissionGuardMiddleware();
    }
  }
}
