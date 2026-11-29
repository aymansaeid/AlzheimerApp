import 'dart:async';
import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/features/auth/domain/repositories/auth_repository.dart';

import '../../../core/di/injection.dart';
import '../../../core/router/app_router.dart';
import '../domain/repository/notification_repository.dart';

@lazySingleton
class NotificationService {
  final NotificationRepository _repository;
  final FlutterSecureStorage _secureStorage;

  final StreamController<String> _careTeamUpdatedController =
      StreamController<String>.broadcast();
  bool _hasSyncedFcmToken = false;

  /// Emits FCM `type` (`ROLE_UPDATED`, `CARE_TEAM_REMOVED`, `CARE_TEAM_JOINED`)
  /// when care-team membership or primary-admin status changes.
  Stream<String> get onCareTeamUpdated => _careTeamUpdatedController.stream;

  NotificationService(
    this._repository,
    this._secureStorage,
  );

  Future<void> initialize() async {
    // 1. Token Değişimi Dinleyicisi
    _repository.onTokenRefresh.listen(_handleTokenRefresh);

    // 2. Uygulama ÖN PLANDAYKEN (Foreground) Gelen Mesajlar
    _repository.onForegroundMessage.listen(_handleForegroundMessage);

    // 3. Uygulama ARKAPLANDAYKEN Bildirime Tıklanarak Açılma
    _repository.onMessageOpenedApp.listen(_handleNotificationClick);
  }

  /// Kullanıcı giriş yapmışsa ve bildirim izni verilmişse mevcut FCM token'ı backend ile senkronize eder.
  Future<void> syncFcmTokenIfAuthenticated({bool force = false}) async {
    if (_hasSyncedFcmToken && !force) return;

    final token = await _secureStorage.read(key: 'jwt_token');
    if (token == null || token.isEmpty) return;

    final hasPermission = await _repository.checkPermissionStatus();
    if (!hasPermission) return;

    try {
      final fcmToken = await _repository.getDeviceToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await getIt<AuthRepository>().updateFcmToken(fcmToken);
        _hasSyncedFcmToken = true;
      }
    } catch (e) {
      debugPrint('FCM Sync Error: $e');
    }
  }

  void resetFcmSyncState() => _hasSyncedFcmToken = false;

  // Token yenilenirse ve kullanıcı login ise backend'e gönder
  Future<void> _handleTokenRefresh(String newToken) async {
    final token = await _secureStorage.read(key: 'jwt_token');
    if (token != null && token.isNotEmpty) {
      try {
        final authRepo = getIt<AuthRepository>();
        await authRepo.updateFcmToken(newToken);
        debugPrint('Yenilenen FCM token backend ile senkronize edildi.');
      } catch (e) {
        debugPrint('FCM Sync Error on refresh: $e');
      }
    }
  }

  // Kullanıcı uygulamayı kullanırken bildirim geldiğinde
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    debugPrint('Foreground Bildirim Alındı: ${message.data}');

    final type = message.data['type'];

    // 1. Senaryo: Güvenli Bölge İhlali (SAFEZONE_EXIT)
    if (type == 'SAFEZONE_EXIT') {
      final patientName = message.data['patientName'] ?? 'Takip edilen kişi';
      final zoneName = message.data['zoneName'] ?? 'Güvenli Alan';

      await _repository.showLocalNotification(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: '⚠️ GÜVENLİ BÖLGE İHLALİ!',
        body: '$patientName adlı kişi $zoneName sınırları dışına çıktı!',
        payload: jsonEncode(message.data),
      );

      // Harita/takip ekranındaki SafeZoneBloc'a event fırlatılabilir:
      // getIt<SafeZoneBloc>().add(SafeZoneBreachedEvent(message.data));
    }
    // 2. Senaryo: İlaç Alma Gecikmesi Uyarısı (MEDICATION_MISSED)
    else if (type == 'MEDICATION_MISSED' || type == 'MEDICATION_DELAYED') {
      final patientName = message.data['patientName'] ?? 'Hasta';
      final medicineName = message.data['medicineName'] ?? 'İlacını';
      final scheduledTime = message.data['scheduledTime'] ?? '';

      final timeText = scheduledTime.isNotEmpty ? ' ($scheduledTime)' : '';

      await _repository.showLocalNotification(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: '💊 İLAÇ GECİKMESİ UYARISI!',
        body: '$patientName saat$timeText $medicineName dozunu henüz almadı!',
        payload: jsonEncode(message.data),
      );
    }
    // 2b. Senaryo: Hastaya İlaç Hatırlatma (MEDICATION_REMINDER)
    else if (type == 'MEDICATION_REMINDER') {
      final medicineName = message.data['medicineName'] ?? 'İlacınız';
      final scheduledTime = message.data['scheduledTime'] ?? '';
      final timeText = scheduledTime.isNotEmpty ? ' ($scheduledTime)' : '';

      await _repository.showLocalNotification(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: '💊 İlacınızı aldınız mı?',
        body: '$medicineName$timeText dozunu alma zamanı geldi.',
        payload: jsonEncode(message.data),
      );
    }
    // 3. Senaryo: Ekip / Admin Yetkisi Değişikliği (ROLE_UPDATED, CARE_TEAM_REMOVED, CARE_TEAM_JOINED)
    else if (type == 'ROLE_UPDATED' ||
        type == 'ADMIN_GRANTED' ||
        type == 'CARE_TEAM_REMOVED' ||
        type == 'CARE_TEAM_JOINED') {
      _careTeamUpdatedController.add(type.toString());
      if (message.notification != null) {
        await _repository.showLocalNotification(
          id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          title: message.notification!.title ?? 'Ekip Güncellemesi',
          body: message.notification!.body ?? '',
          payload: jsonEncode(message.data),
        );
      }
    }
    // Standart bildirim (eğer özel type eşleşmediyse ve notification alanı doluysa)
    else if (message.notification != null) {
      await _repository.showLocalNotification(
        id: message.hashCode,
        title: message.notification!.title ?? 'Bildirim',
        body: message.notification!.body ?? '',
        payload: jsonEncode(message.data),
      );
    }
  }

  // Kullanıcı telefonun üst çekmecesindeki bildirime tıkladığında
  void _handleNotificationClick(RemoteMessage message) {
    debugPrint('Bildirime tıklandı: ${message.data}');
    final type = message.data['type'];

    if (type == 'SAFEZONE_EXIT') {
      final patientId = message.data['patientId']?.toString();
      debugPrint('SAFEZONE_EXIT for patient: $patientId');
      if (patientId != null && patientId.isNotEmpty) {
        appRouter.go('/caregiver/map?patientId=$patientId');
      } else {
        appRouter.go('/caregiver/map');
      }
    } else if (type == 'MEDICATION_REMINDER') {
      appRouter.go('/patient/medications');
    } else if (type == 'MEDICATION_MISSED' || type == 'MEDICATION_DELAYED') {
      appRouter.go('/caregiver/medications');
    } else if (type == 'ROLE_UPDATED' ||
        type == 'ADMIN_GRANTED' ||
        type == 'CARE_TEAM_REMOVED' ||
        type == 'CARE_TEAM_JOINED') {
      _careTeamUpdatedController.add(type.toString());
    }
  }
}
