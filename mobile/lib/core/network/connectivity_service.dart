import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

/// Monitors OS network transport and verifies actual internet reachability.
@lazySingleton
class ConnectivityService {
  final Connectivity _connectivity;
  final InternetConnection _internetConnection;

  final StreamController<bool> _statusController =
      StreamController<bool>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<InternetStatus>? _internetSubscription;
  Future<bool>? _inFlightCheck;
  bool? _lastKnownStatus;

  ConnectivityService()
      : _connectivity = Connectivity(),
        _internetConnection = InternetConnection() {
    _startListeners();
  }

  @visibleForTesting
  ConnectivityService.forTest({
    required Connectivity connectivity,
    required InternetConnection internetConnection,
  })  : _connectivity = connectivity,
        _internetConnection = internetConnection {
    _startListeners();
  }

  /// Emits `true` when real internet access is available, `false` otherwise.
  Stream<bool> get onStatusChanged => _statusController.stream;

  /// Latest known connectivity state, or `null` if no check has completed yet.
  bool? get lastKnownStatus => _lastKnownStatus;

  void _startListeners() {
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      _,
    ) {
      unawaited(hasInternetConnection());
    });

    _internetSubscription = _internetConnection.onStatusChange.listen((status) {
      final isConnected = status == InternetStatus.connected;
      if (isConnected) {
        _emitIfChanged(true);
      } else {
        unawaited(hasInternetConnection());
      }
    });
  }

  /// Checks whether the device has an active transport and real internet access.
  Future<bool> hasInternetConnection() {
    final existing = _inFlightCheck;
    if (existing != null) return existing;

    final future = _performCheck().whenComplete(() {
      _inFlightCheck = null;
    });
    _inFlightCheck = future;
    return future;
  }

  Future<bool> _performCheck() async {
    try {
      // Do not short-circuit on ConnectivityResult.none because iOS Simulator
      // can report none even when host network access is available.
      final hasInternet = await _internetConnection.hasInternetAccess;
      _emitIfChanged(hasInternet);
      return hasInternet;
    } catch (_) {
      _emitIfChanged(false);
      return false;
    }
  }

  /// Triggers an immediate background connectivity verification.
  void triggerImmediateCheck() {
    unawaited(hasInternetConnection());
  }

  void _emitIfChanged(bool isConnected) {
    if (_lastKnownStatus == isConnected) return;
    _lastKnownStatus = isConnected;
    if (!_statusController.isClosed) {
      _statusController.add(isConnected);
    }
  }

  @disposeMethod
  void dispose() {
    unawaited(_connectivitySubscription?.cancel());
    unawaited(_internetSubscription?.cancel());
    unawaited(_statusController.close());
  }
}
