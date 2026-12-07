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
  bool _isForeground = true;
  bool _suppressOfflineStream = false;

  ConnectivityOverlayCubit(this._connectivityService)
    : super(const ConnectivityOverlayState()) {
    _subscription = _connectivityService.onStatusChanged.listen((isConnected) {
      if (!_isForeground) return;
      if (!isConnected && _suppressOfflineStream) return;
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

  void onAppBackgrounded() {
    _isForeground = false;
    _connectivityService.setForeground(false);
  }

  Future<void> onAppResumed() async {
    _isForeground = true;
    _connectivityService.setForeground(true);
    final wasOnline = !state.isOffline;
    final hasInternet = await recheck(suppressOfflineEmit: wasOnline);
    if (!hasInternet && wasOnline && _isForeground) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (_isForeground) {
        await recheck();
      }
    }
  }

  Future<bool> recheck({bool suppressOfflineEmit = false}) async {
    if (_inFlight) return !state.isOffline;
    _inFlight = true;
    _suppressOfflineStream = suppressOfflineEmit;
    emit(state.copyWith(isChecking: true));

    try {
      final hasInternet = await _connectivityService.hasInternetConnection();
      if (hasInternet || !suppressOfflineEmit) {
        emit(
          state.copyWith(
            isOffline: !hasInternet,
            isChecking: false,
            hasCheckedOnce: true,
          ),
        );
      } else {
        emit(state.copyWith(isChecking: false));
      }
      return hasInternet;
    } finally {
      _suppressOfflineStream = false;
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
