import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/network/connectivity_service.dart';

import 'connectivity_overlay_state.dart';

@lazySingleton
class ConnectivityOverlayCubit extends Cubit<ConnectivityOverlayState> {
  final ConnectivityService _connectivityService;
  StreamSubscription<bool>? _subscription;
  bool _inFlight = false;

  ConnectivityOverlayCubit(this._connectivityService)
    : super(const ConnectivityOverlayState()) {
    _subscription = _connectivityService.onStatusChanged.listen((isConnected) {
      emit(
        state.copyWith(
          isOffline: !isConnected,
          isChecking: false,
          hasCheckedOnce: true,
        ),
      );
    });
    unawaited(recheck());
  }

  Future<bool> recheck() async {
    if (_inFlight) return !state.isOffline;
    _inFlight = true;
    emit(state.copyWith(isChecking: true));

    try {
      final hasInternet = await _connectivityService.hasInternetConnection();
      emit(
        state.copyWith(
          isOffline: !hasInternet,
          isChecking: false,
          hasCheckedOnce: true,
        ),
      );
      return hasInternet;
    } finally {
      _inFlight = false;
      if (state.isChecking) {
        emit(state.copyWith(isChecking: false));
      }
    }
  }

  Future<void> openNetworkSettings() async {
    try {
      await AppSettings.openAppSettings(type: AppSettingsType.wifi);
    } catch (_) {
      await AppSettings.openAppSettings();
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
