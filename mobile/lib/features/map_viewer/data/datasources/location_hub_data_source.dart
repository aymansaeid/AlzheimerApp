import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:signalr_netcore/signalr_client.dart';

/// Gerçek zamanlı konum ve güvenli bölge güncellemelerini SignalR üzerinden
/// dinleyen veri kaynağı sözleşmesidir.
abstract class LocationHubDataSource {
  /// Backend'den gelen anlık hasta konum güncellemeleri akışı.
  Stream<Map<String, dynamic>> get locationUpdates;

  /// Backend'den gelen anlık güvenli bölge listesi güncellemeleri akışı.
  Stream<Map<String, dynamic>> get safeZonesUpdates;

  /// SignalR hub'ına bağlanır ve belirtilen [patientIds] hastalarına abone olur.
  Future<void> connectAndSubscribe(Iterable<String> patientIds);

  /// Aktif SignalR bağlantısını kapatır ve abonelik durumunu temizler.
  Future<void> disconnect();
}

/// SignalR (`/hubs/location`) istemcisini yöneten [LocationHubDataSource] uygulamasıdır.
///
/// Bağlantı kopması durumunda otomatik yeniden bağlanır ve yeniden bağlandığında
/// `_resubscribe` ile takip edilen hastalara tekrar abone olur. Yarış durumlarını
/// engellemek için [_connectionGeneration] nesil sayacını kullanır.
@LazySingleton(as: LocationHubDataSource)
class LocationHubDataSourceImpl implements LocationHubDataSource {
  /// SignalR JWT kimlik doğrulaması için kullanılan güvenli depolama.
  final FlutterSecureStorage _secureStorage;

  /// Aktif SignalR hub bağlantı nesnesi.
  HubConnection? _hub;

  /// Eski asenkron bağlantı/abonelik çağrılarını geçersiz kılan nesil sayacı.
  int _connectionGeneration = 0;

  /// Abone olunan hasta kimliklerinin güncel kümesi.
  final Set<String> _subscribedPatientIds = {};

  /// `ReceiveLocationUpdate` olaylarını yayınlayan broadcast controller.
  final StreamController<Map<String, dynamic>> _locationUpdatesController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// `SafeZonesUpdated` olaylarını yayınlayan broadcast controller.
  final StreamController<Map<String, dynamic>> _safeZonesUpdatesController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// Verilen [_secureStorage] bağımlılığıyla veri kaynağını oluşturur.
  LocationHubDataSourceImpl(this._secureStorage);

  /// Anlık hasta konum güncellemelerini yayınlayan akış.
  @override
  Stream<Map<String, dynamic>> get locationUpdates =>
      _locationUpdatesController.stream;

  /// Anlık güvenli bölge güncellemelerini yayınlayan akış.
  @override
  Stream<Map<String, dynamic>> get safeZonesUpdates =>
      _safeZonesUpdatesController.stream;

  /// `/hubs/location` SignalR hub'ına JWT ile bağlanır ve [patientIds]
  /// listesindeki hastaların canlı takibine abone olur.
  ///
  /// Zaten aynı hasta kümesiyle bağlıysa gereksiz yeniden bağlantı açmaz;
  /// listeden hasta çıkarıldıysa eski bağlantıyı kapatıp temiz abonelik kurar.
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

    // Aynı hasta setiyle zaten bağlıysa bağlantıyı yeniden kurma.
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
              // Her bağlantı/yeniden bağlanma denemesinde güncel JWT token'ı oku.
              accessTokenFactory: () async =>
                  (await _secureStorage.read(key: 'jwt_token')) ?? '',
            ),
          )
          .withAutomaticReconnect()
          .build();

      // Sunucunun yayınladığı anlık konum güncellemelerini stream'e aktar.
      createdHub.on('ReceiveLocationUpdate', (args) {
        if (args == null || args.isEmpty) return;
        final raw = args[0];
        if (raw is Map) {
          _locationUpdatesController.add(Map<String, dynamic>.from(raw));
        }
      });

      // Sunucunun yayınladığı güvenli bölge değişikliklerini stream'e aktar.
      createdHub.on('SafeZonesUpdated', (args) {
        if (args == null || args.isEmpty) return;
        final raw = args[0];
        if (raw is Map) {
          _safeZonesUpdatesController.add(Map<String, dynamic>.from(raw));
        }
      });

      // Yeniden bağlantı tamamlandığında tüm hastalara otomatik tekrar abone ol.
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

    // Bekleme sırasında daha yeni bir bağlantı/disconnect gerçekleştiyse çık.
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

  /// Bağlı [hub] üzerinden [_subscribedPatientIds] kümesindeki her hasta için
  /// `SubscribeToPatientTracking` sunucu metodunu çağırır.
  ///
  /// [generation] değeri güncel nesille eşleşmezse veya bağlantı kapanırsa
  /// döngüyü erken sonlandırır.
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

  /// Aktif SignalR bağlantısını sonlandırır ve abonelik listesini sıfırlar.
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
