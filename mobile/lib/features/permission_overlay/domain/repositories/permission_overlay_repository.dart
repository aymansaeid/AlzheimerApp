import '../entities/permission_guard_snapshot.dart';

abstract class PermissionOverlayRepository {
  Future<PermissionGuardSnapshot> checkRequiredPermissions(
    UserPermissionRole role,
  );

  Future<PermissionGuardSnapshot> requestPermission(
    UserPermissionRole role,
    RequiredPermissionType type,
  );

  Future<void> openSettingsFor(RequiredPermissionType type);

  void resetSessionState();
}
