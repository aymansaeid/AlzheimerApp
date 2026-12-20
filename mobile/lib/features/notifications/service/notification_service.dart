import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_state.dart';

import '../../../core/di/injection.dart';
import '../../../core/router/app_router.dart';
import '../data/datasources/notification_local_data_source.dart';
import '../domain/entities/notification_payload.dart';
import '../domain/repository/notification_repository.dart';
import '../domain/usecases/mark_alert_as_read.dart';

@lazySingleton
class NotificationService {
  final NotificationRepository _repository;
  final FlutterSecureStorage _secureStorage;

  final StreamController<String> _careTeamUpdatedController =
      StreamController<String>.broadcast();
  final StreamController<NotificationPayload> _careTeamEventController =
      StreamController<NotificationPayload>.broadcast();
  final StreamController<NotificationPayload> _alertReceivedController =
      StreamController<NotificationPayload>.broadcast();
  final StreamController<NotificationPayload> _locationStatusUpdatedController =
      StreamController<NotificationPayload>.broadcast();
  final StreamController<NotificationPayload> _notificationTapController =
      StreamController<NotificationPayload>.broadcast();

  bool _initialized = false;
  bool _hasSyncedFcmToken = false;
  NotificationPayload? _pendingPayload;
  String? _lastHandledTapKey;
  DateTime? _lastHandledTapAt;
  int _localNotificationSeq = 0;

  /// Emits FCM `type` (`ROLE_UPDATED`, `CARE_TEAM_REMOVED`, `CARE_TEAM_JOINED`)
  /// when care-team membership or primary-admin status changes.
  Stream<String> get onCareTeamUpdated => _careTeamUpdatedController.stream;

  /// Emits structured payload when care-team membership or primary-admin status changes.
  Stream<NotificationPayload> get onCareTeamEvent =>
      _careTeamEventController.stream;

  /// Emits structured payload when a foreground alert (`SAFEZONE_EXIT` non-reminder,
  /// `LOCATION_LOST`, `EMERGENCY_SOS`, `MEDICATION_MISSED`) arrives.
  Stream<NotificationPayload> get onAlertReceived =>
      _alertReceivedController.stream;

  /// Emits structured payload when a foreground location/zone status event
  /// (`SAFEZONE_EXIT`, `SAFEZONE_RETURN`, `LOCATION_RESTORED`) arrives.
  Stream<NotificationPayload> get onLocationStatusUpdated =>
      _locationStatusUpdatedController.stream;

  /// Emits structured payload when the user taps a notification (remote or local).
  Stream<NotificationPayload> get onNotificationTap =>
      _notificationTapController.stream;

  NotificationService(this._repository, this._secureStorage);

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _repository.configureForegroundPresentation();

    // 1. Token Değişimi Dinleyicisi
    _repository.onTokenRefresh.listen(_handleTokenRefresh);

    // 2. Uygulama ÖN PLANDAYKEN (Foreground) Gelen Mesajlar
    _repository.onForegroundMessage.listen(_handleForegroundMessage);

    // 3. Uygulama ARKAPLANDAYKEN Bildirime Tıklanarak Açılma (FCM)
    _repository.onMessageOpenedApp.listen(_handleRemoteNotificationClick);

    // 4. Yerel Bildirime Tıklanarak Açılma (Foreground FCM yerel banner veya ilaç alarmı)
    _repository.onLocalNotificationTap.listen(_handleLocalNotificationClick);

    // 5. Uygulama TAMAMEN KAPALIYKEN (Terminated) Bildirime Tıklanarak Açılma
    final initialRemote = await _repository.getInitialRemoteMessage();
    if (initialRemote != null && initialRemote.data.isNotEmpty) {
      _pendingPayload = NotificationPayload.fromMap(initialRemote.data);
    } else {
      final initialLocal = await _repository.getInitialLocalNotificationPayload();
      final parsedLocal = NotificationPayload.tryFromJsonString(initialLocal);
      if (parsedLocal != null) {
        _pendingPayload = parsedLocal;
      }
    }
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

  void clearPendingNotification() {
    _pendingPayload = null;
  }

  String? consumePendingRouteIfCompatible(AuthAuthenticated authState) {
    final payload = _pendingPayload;
    if (payload == null) return null;
    _pendingPayload = null;

    if (!authState.isSetupComplete) return null;

    final route = payload.resolveRouteForRole(authState.user.role);
    if (route == null) return null;

    _lastHandledTapKey = payload.dedupKey;
    _lastHandledTapAt = DateTime.now();

    unawaited(_markAlertAsReadIfPresent(payload));

    if (payload.isCareTeamEvent) {
      Future.microtask(() => _emitCareTeam(payload));
    }

    return route;
  }

  int _nextNotificationId() {
    _localNotificationSeq = (_localNotificationSeq + 1) & 0x0FFFFFFF;
    return ((DateTime.now().millisecondsSinceEpoch & 0x0FFFFFFF) +
            _localNotificationSeq) &
        0x7FFFFFFF;
  }

  void _emitCareTeam(NotificationPayload payload) {
    if (payload.rawType.isNotEmpty) {
      _careTeamUpdatedController.add(payload.rawType);
    }
    _careTeamEventController.add(payload);
  }

  // Token yenilenirse ve kullanıcı login ise backend'e gönder
  Future<void> _handleTokenRefresh(String newToken) async {
    final authState = getIt<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;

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
    final authState = getIt<AuthBloc>().state;
    if (authState is! AuthAuthenticated) {
      debugPrint(
        'Foreground bildirim yoksayıldı (oturum kapalı): ${message.data['type']}',
      );
      return;
    }

    final payload = NotificationPayload.fromMap(message.data);
    if ((payload.isCaregiverAction && authState.user.role != 'caregiver') ||
        (payload.isPatientAction && authState.user.role != 'patient')) {
      debugPrint(
        'Foreground bildirim yoksayıldı (rol uyumsuz: ${authState.user.role} vs ${payload.rawType})',
      );
      return;
    }

    debugPrint('Foreground Bildirim Alındı: ${message.data}');

    final notifTitle = message.notification?.title?.trim();
    final notifBody = message.notification?.body?.trim();
    final encodedPayload = jsonEncode(message.data);

    switch (payload.actionType) {
      case NotificationActionType.safeZoneExit:
        if (!payload.isReminder) {
          _alertReceivedController.add(payload);
        }
        _locationStatusUpdatedController.add(payload);
        final patientName = payload.patientName ?? 'Takip edilen kişi';
        final zoneName = payload.zoneName ?? 'Güvenli Alan';
        final fallbackTitle = payload.isReminder
            ? '⚠️ Hâlâ güvenli bölge dışında'
            : '⚠️ Güvenli bölge ihlali!';
        final fallbackBody = payload.isReminder
            ? (payload.minutesOutside != null
                  ? '$patientName ${payload.minutesOutside} dakikadır güvenli bölgenin dışında.'
                  : '$patientName hâlâ güvenli bölgenin dışında.')
            : '$patientName güvenli bölgenin ($zoneName) dışına çıktı!';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : fallbackTitle,
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : fallbackBody,
          payload: encodedPayload,
          channel: LocalNotificationChannel.safeZone,
        );

      case NotificationActionType.safeZoneReturn:
        _locationStatusUpdatedController.add(payload);
        final patientName = payload.patientName ?? 'Takip edilen kişi';
        final fallbackBody = payload.zoneName != null
            ? '$patientName güvenli bölgeye (${payload.zoneName}) geri döndü.'
            : '$patientName güvenli bölgeye geri döndü.';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : '✅ Güvenli bölgeye döndü',
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : fallbackBody,
          payload: encodedPayload,
          channel: LocalNotificationChannel.statusUpdate,
        );

      case NotificationActionType.locationLost:
        _alertReceivedController.add(payload);
        final patientName = payload.patientName ?? 'Hasta';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : '📵 Konum alınamıyor',
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : '$patientName hastasından 1 saattir konum alınamıyor. Telefonu kapalı veya internetsiz olabilir.',
          payload: encodedPayload,
          channel: LocalNotificationChannel.safeZone,
        );

      case NotificationActionType.locationRestored:
        _locationStatusUpdatedController.add(payload);
        final patientName = payload.patientName ?? 'Hasta';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : '✅ Konum tekrar alınıyor',
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : '$patientName hastasından tekrar konum alınıyor.',
          payload: encodedPayload,
          channel: LocalNotificationChannel.statusUpdate,
        );

      case NotificationActionType.emergencySos:
        _alertReceivedController.add(payload);
        final patientName = payload.patientName ?? 'Hasta';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : '🆘 ACİL DURUM',
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : (payload.message ?? '$patientName acil yardım istiyor!'),
          payload: encodedPayload,
          channel: LocalNotificationChannel.emergencySos,
        );

      case NotificationActionType.medicationMissed:
        _alertReceivedController.add(payload);
        final patientName = payload.patientName ?? 'Hasta';
        final medicineName = payload.medicineName ?? 'ilaç';
        final timePrefix = payload.scheduledTime != null
            ? 'saat ${payload.scheduledTime} '
            : '';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : '💊 İlaç alınmadı',
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : '$patientName, $timePrefix$medicineName dozunu almadı.',
          payload: encodedPayload,
          channel: LocalNotificationChannel.medication,
        );

      case NotificationActionType.medicationReminder:
        final medicineName = payload.medicineName ?? 'İlaç';
        final timePrefix = payload.scheduledTime != null
            ? 'Saat ${payload.scheduledTime} '
            : '';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : '💊 İlacınızı aldınız mı?',
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : '$timePrefix$medicineName dozunuz bekliyor. Aldıysanız uygulamadan işaretleyin.',
          payload: encodedPayload,
          channel: LocalNotificationChannel.medication,
        );

      case NotificationActionType.roleUpdated:
        _emitCareTeam(payload);
        final patientName = payload.patientName ?? 'Hasta';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : '👑 Bakım ekibi yöneticisi oldunuz',
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : '$patientName için yönetici yetkisi size devredildi.',
          payload: encodedPayload,
          channel: LocalNotificationChannel.careTeam,
        );

      case NotificationActionType.careTeamJoined:
        _emitCareTeam(payload);
        final memberName = payload.memberName ?? 'Yeni üye';
        final patientName = payload.patientName ?? 'hasta';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : 'Bakım ekibine yeni üye katıldı',
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : '$memberName, $patientName bakım ekibine katıldı.',
          payload: encodedPayload,
          channel: LocalNotificationChannel.careTeam,
        );

      case NotificationActionType.careTeamRemoved:
        _emitCareTeam(payload);
        final patientName = payload.patientName ?? 'bu';
        await _repository.showLocalNotification(
          id: _nextNotificationId(),
          title: (notifTitle != null && notifTitle.isNotEmpty)
              ? notifTitle
              : 'Bakım ekibinden çıkarıldınız',
          body: (notifBody != null && notifBody.isNotEmpty)
              ? notifBody
              : 'Artık $patientName hastasının bakım ekibinde değilsiniz.',
          payload: encodedPayload,
          channel: LocalNotificationChannel.careTeam,
        );

      case NotificationActionType.networkUpdated:
        _emitCareTeam(payload);

      case NotificationActionType.unknown:
        if (message.notification != null) {
          await _repository.showLocalNotification(
            id: _nextNotificationId(),
            title: (notifTitle != null && notifTitle.isNotEmpty)
                ? notifTitle
                : 'Bildirim',
            body: notifBody ?? '',
            payload: encodedPayload,
            channel: LocalNotificationChannel.general,
          );
        }
    }
  }

  void _handleRemoteNotificationClick(RemoteMessage message) {
    debugPrint('FCM bildirime tıklandı: ${message.data}');
    if (message.data.isEmpty) return;
    _handlePayloadTap(NotificationPayload.fromMap(message.data));
  }

  void _handleLocalNotificationClick(String rawPayload) {
    debugPrint('Yerel bildirime tıklandı: $rawPayload');
    final payload = NotificationPayload.tryFromJsonString(rawPayload);
    if (payload == null) return;
    _handlePayloadTap(payload);
  }

  void _handlePayloadTap(NotificationPayload payload) {
    final now = DateTime.now();
    if (_lastHandledTapKey == payload.dedupKey &&
        _lastHandledTapAt != null &&
        now.difference(_lastHandledTapAt!) < const Duration(milliseconds: 1500)) {
      return;
    }

    final authState = getIt<AuthBloc>().state;
    if (authState is AuthInitial || authState is AuthLoading) {
      _pendingPayload = payload;
      return;
    }
    if (authState is! AuthAuthenticated || !authState.isSetupComplete) {
      _pendingPayload = null;
      return;
    }

    final route = payload.resolveRouteForRole(authState.user.role);
    if (route == null) return;

    _lastHandledTapKey = payload.dedupKey;
    _lastHandledTapAt = now;

    unawaited(_markAlertAsReadIfPresent(payload));

    if (payload.isCareTeamEvent) {
      _emitCareTeam(payload);
    }

    _navigateSafely(route);
    _notificationTapController.add(payload);
  }

  Future<void> _markAlertAsReadIfPresent(NotificationPayload payload) async {
    final alertId = payload.alertId;
    if (alertId == null || alertId.isEmpty) return;
    if (!getIt.isRegistered<MarkAlertAsRead>()) return;

    try {
      final result = await getIt<MarkAlertAsRead>()(alertId);
      result.fold(
        (failure) => debugPrint(
          'Notification markAlertAsRead failed ($alertId): ${failure.message}',
        ),
        (_) {},
      );
    } catch (e) {
      debugPrint('Notification markAlertAsRead error ($alertId): $e');
    }
  }

  void _navigateSafely(String route) {
    void go() {
      try {
        appRouter.go(route);
      } catch (e) {
        debugPrint('Notification navigation error ($route): $e');
      }
    }

    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      go();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => go());
    }
  }
}
