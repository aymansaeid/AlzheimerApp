import 'package:injectable/injectable.dart';
import '../entities/permission_guard_snapshot.dart';
import '../repositories/permission_overlay_repository.dart';

@injectable
class RequestRequiredPermissionUseCase {
  final PermissionOverlayRepository _repository;

  RequestRequiredPermissionUseCase(this._repository);

  Future<PermissionGuardSnapshot> call(
    UserPermissionRole role,
    RequiredPermissionType type,
  ) {
    return _repository.requestPermission(role, type);
  }
}
