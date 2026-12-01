import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/features/notifications/service/notification_service.dart';

import '../../domain/entities/permission_guard_snapshot.dart';
import '../../domain/repositories/permission_overlay_repository.dart';
import '../../domain/usecases/check_required_permissions_usecase.dart';
import '../../domain/usecases/open_permission_settings_usecase.dart';
import '../../domain/usecases/request_required_permission_usecase.dart';
import 'permission_overlay_state.dart';

@lazySingleton
class PermissionOverlayCubit extends Cubit<PermissionOverlayState> {
  final CheckRequiredPermissionsUseCase _checkRequiredPermissionsUseCase;
  final RequestRequiredPermissionUseCase _requestRequiredPermissionUseCase;
  final OpenPermissionSettingsUseCase _openPermissionSettingsUseCase;
  final PermissionOverlayRepository _repository;
  final NotificationService _notificationService;

  bool _inFlight = false;
  bool _pendingRecheck = false;

  PermissionOverlayCubit(
    this._checkRequiredPermissionsUseCase,
    this._requestRequiredPermissionUseCase,
    this._openPermissionSettingsUseCase,
    this._repository,
    this._notificationService,
  ) : super(const PermissionOverlayState());

  Future<void> evaluate({
    required UserPermissionRole? role,
    required bool isProtectedRoute,
  }) async {
    if (role == null) {
      reset();
      return;
    }

    if (!isProtectedRoute) {
      _pendingRecheck = false;
      emit(
        state.copyWith(
          isActive: false,
          isChecking: false,
          isRequesting: false,
          activeRole: role,
        ),
      );
      return;
    }

    final roleChanged = state.activeRole != role;
    final wasInactive = !state.isActive;

    emit(
      state.copyWith(
        isActive: true,
        activeRole: role,
        clearSnapshot: roleChanged,
      ),
    );

    if (roleChanged || wasInactive || state.snapshot == null) {
      await recheckCurrent();
    }
  }

  Future<void> recheckCurrent() async {
    final role = state.activeRole;
    if (!state.isActive || role == null) return;

    if (_inFlight) {
      _pendingRecheck = true;
      return;
    }

    _inFlight = true;
    emit(state.copyWith(isChecking: true));

    try {
      while (true) {
        final currentRole = state.activeRole;
        if (!state.isActive || currentRole == null) break;

        final snapshot = await _checkRequiredPermissionsUseCase(currentRole);
        if (!state.isActive) break;

        emit(state.copyWith(isChecking: false, snapshot: snapshot));

        if (_pendingRecheck) {
          _pendingRecheck = false;
          emit(state.copyWith(isChecking: true));
          continue;
        }
        break;
      }
    } finally {
      _inFlight = false;
      if (state.isChecking) {
        emit(state.copyWith(isChecking: false));
      }
    }
  }

  Future<void> requestCurrentPermission() async {
    final role = state.activeRole;
    final blocking = state.snapshot?.currentBlockingPermission;
    if (!state.isActive || role == null || blocking == null) return;
    if (_inFlight) return;

    _inFlight = true;
    emit(state.copyWith(isRequesting: true));

    try {
      final snapshot = await _requestRequiredPermissionUseCase(role, blocking);
      if (state.isActive) {
        emit(state.copyWith(isRequesting: false, snapshot: snapshot));
      }
    } finally {
      _inFlight = false;
      if (state.isRequesting) {
        emit(state.copyWith(isRequesting: false));
      }
      if (_pendingRecheck) {
        _pendingRecheck = false;
        unawaited(recheckCurrent());
      }
    }
  }

  Future<void> openSettingsForCurrentPermission() async {
    final blocking = state.snapshot?.currentBlockingPermission;
    if (blocking == null) return;
    await _openPermissionSettingsUseCase(blocking);
  }

  void reset() {
    _pendingRecheck = false;
    _repository.resetSessionState();
    _notificationService.resetFcmSyncState();
    emit(const PermissionOverlayState());
  }
}
