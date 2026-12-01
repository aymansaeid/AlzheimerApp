import 'package:equatable/equatable.dart';
import '../../domain/entities/permission_guard_snapshot.dart';

class PermissionOverlayState extends Equatable {
  final bool isActive;
  final bool isChecking;
  final bool isRequesting;
  final UserPermissionRole? activeRole;
  final PermissionGuardSnapshot? snapshot;

  const PermissionOverlayState({
    this.isActive = false,
    this.isChecking = false,
    this.isRequesting = false,
    this.activeRole,
    this.snapshot,
  });

  bool get shouldShowOverlay =>
      isActive && snapshot != null && !snapshot!.isAllGranted;

  PermissionOverlayState copyWith({
    bool? isActive,
    bool? isChecking,
    bool? isRequesting,
    UserPermissionRole? activeRole,
    bool clearActiveRole = false,
    PermissionGuardSnapshot? snapshot,
    bool clearSnapshot = false,
  }) {
    return PermissionOverlayState(
      isActive: isActive ?? this.isActive,
      isChecking: isChecking ?? this.isChecking,
      isRequesting: isRequesting ?? this.isRequesting,
      activeRole: clearActiveRole ? null : (activeRole ?? this.activeRole),
      snapshot: clearSnapshot ? null : (snapshot ?? this.snapshot),
    );
  }

  @override
  List<Object?> get props => [
        isActive,
        isChecking,
        isRequesting,
        activeRole,
        snapshot,
      ];
}
