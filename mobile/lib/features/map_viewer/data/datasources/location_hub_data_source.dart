import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:signalr_netcore/signalr_client.dart';

abstract class LocationHubDataSource {
  Stream<Map<String, dynamic>> get locationUpdates;
  Stream<Map<String, dynamic>> get safeZonesUpdates;
  Future<void> connectAndSubscribe(Iterable<String> patientIds);
  Future<void> disconnect();
}

@LazySingleton(as: LocationHubDataSource)
class LocationHubDataSourceImpl implements LocationHubDataSource {
  final FlutterSecureStorage _secureStorage;

  HubConnection? _hub;
  int _connectionGeneration = 0;
  final Set<String> _subscribedPatientIds = {};
  final StreamController<Map<String, dynamic>> _locationUpdatesController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _safeZonesUpdatesController =
      StreamController<Map<String, dynamic>>.broadcast();

  LocationHubDataSourceImpl(this._secureStorage);

  @override
  Stream<Map<String, dynamic>> get locationUpdates =>
      _locationUpdatesController.stream;

  @override
  Stream<Map<String, dynamic>> get safeZonesUpdates =>
      _safeZonesUpdatesController.stream;

  @override
  Future<void> connectAndSubscribe(Iterable<String> patientIds) async {
    final rawBaseUrl = dotenv.env['BASE_URL'] ?? '';
    if (rawBaseUrl.isEmpty) {
      debugPrint('LocationHubDataSource: BASE_URL boş, SignalR bağlanamadı.');
      return;
    }

    final cleanBaseUrl = rawBaseUrl.endsWith('/')
        ? rawBaseUrl.substring(0, rawBaseUrl.length - 1)
        : rawBaseUrl;

    final nextIds = patientIds.where((id) => id.isNotEmpty).toSet();
    if (nextIds.isEmpty) {
      await disconnect();
      return;
    }

    final hadRemovedPatient = _subscribedPatientIds.any(
      (id) => !nextIds.contains(id),
    );
    if (_hub != null &&
        _hub!.state == HubConnectionState.Connected &&
        !hadRemovedPatient &&
        _subscribedPatientIds.length == nextIds.length &&
        _subscribedPatientIds.containsAll(nextIds)) {
      return;
    }

    if (hadRemovedPatient && _hub != null) {
      await disconnect();
    }

    final generation = ++_connectionGeneration;
    _subscribedPatientIds
      ..clear()
      ..addAll(nextIds);

    HubConnection? hub = _hub;
    if (hub == null) {
      final createdHub = HubConnectionBuilder()
          .withUrl(
            '$cleanBaseUrl/hubs/location',
            options: HttpConnectionOptions(
              accessTokenFactory: () async =>
                  (await _secureStorage.read(key: 'jwt_token')) ?? '',
            ),
          )
          .withAutomaticReconnect()
          .build();

      createdHub.on('ReceiveLocationUpdate', (args) {
        if (args == null || args.isEmpty) return;
        final raw = args[0];
        if (raw is Map) {
          _locationUpdatesController.add(Map<String, dynamic>.from(raw));
        }
      });

      createdHub.on('SafeZonesUpdated', (args) {
        if (args == null || args.isEmpty) return;
        final raw = args[0];
        if (raw is Map) {
          _safeZonesUpdatesController.add(Map<String, dynamic>.from(raw));
        }
      });

      createdHub.onreconnected(({String? connectionId}) {
        if (!identical(_hub, createdHub)) return;
        debugPrint('LocationHubDataSource: Yeniden bağlandı ($connectionId).');
        unawaited(_resubscribe(createdHub, _connectionGeneration));
      });

      createdHub.onclose(({Exception? error}) {
        debugPrint('LocationHubDataSource: Bağlantı kapandı ($error).');
        if (identical(_hub, createdHub)) {
          _hub = null;
        }
      });

      _hub = createdHub;
      hub = createdHub;
    }

    if (hub.state == HubConnectionState.Disconnected) {
      await hub.start();
      debugPrint('LocationHubDataSource: Bağlandı (${hub.connectionId}).');
    }

    if (generation != _connectionGeneration || !identical(_hub, hub)) {
      if (hub.state != HubConnectionState.Disconnected) {
        try {
          await hub.stop();
        } catch (_) {}
      }
      return;
    }

    await _resubscribe(hub, generation);
  }

  Future<void> _resubscribe(HubConnection hub, int generation) async {
    if (generation != _connectionGeneration ||
        !identical(_hub, hub) ||
        hub.state != HubConnectionState.Connected) {
      return;
    }

    final idsSnapshot = List<String>.from(_subscribedPatientIds);
    for (final id in idsSnapshot) {
      if (generation != _connectionGeneration ||
          !identical(_hub, hub) ||
          hub.state != HubConnectionState.Connected) {
        return;
      }
      try {
        await hub.invoke('SubscribeToPatientTracking', args: [id]);
      } catch (e) {
        debugPrint('LocationHubDataSource: $id aboneliği başarısız: $e');
      }
    }
  }

  @override
  Future<void> disconnect() async {
    _connectionGeneration++;
    final hub = _hub;
    _hub = null;
    _subscribedPatientIds.clear();
    if (hub != null && hub.state != HubConnectionState.Disconnected) {
      try {
        await hub.stop();
      } catch (e) {
        debugPrint('LocationHubDataSource: stop hatası: $e');
      }
    }
  }
}
