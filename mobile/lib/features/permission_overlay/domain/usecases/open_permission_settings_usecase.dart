import 'package:injectable/injectable.dart';
import '../entities/permission_guard_snapshot.dart';
import '../repositories/permission_overlay_repository.dart';

@injectable
class OpenPermissionSettingsUseCase {
  final PermissionOverlayRepository _repository;

  OpenPermissionSettingsUseCase(this._repository);

  Future<void> call(RequiredPermissionType type) {
    return _repository.openSettingsFor(type);
  }
}
