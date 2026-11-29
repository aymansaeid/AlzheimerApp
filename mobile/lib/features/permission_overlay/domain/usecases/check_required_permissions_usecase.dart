import 'package:injectable/injectable.dart';
import '../entities/permission_guard_snapshot.dart';
import '../repositories/permission_overlay_repository.dart';

@injectable
class CheckRequiredPermissionsUseCase {
  final PermissionOverlayRepository _repository;

  CheckRequiredPermissionsUseCase(this._repository);

  Future<PermissionGuardSnapshot> call(UserPermissionRole role) {
    return _repository.checkRequiredPermissions(role);
  }
}
