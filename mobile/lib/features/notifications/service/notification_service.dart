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

/// Uygulama genelinde uzak (FCM) ve yerel bildirim yaşam döngüsünü orkestre
/// eden merkezi servistir.
///
/// Görevleri şunlardır:
/// - Uygulama başlangıcında ön plan, arka plan, kapalı durum (terminated) ve
///   token yenileme dinleyicilerini tek merkezde bağlamak.
/// - Ön planda gelen FCM mesajlarını rol ve oturum kontrolünden geçirip uygun
///   yerel bildirim kanalında göstermek ve ilgili broadcast stream'leri beslemek.
/// - Bildirim tıklamalarını 1500 ms dedup ile süzüp ilgili uyarıyı okundu
///   işaretlemek ve `go_router` üzerinden güvenli biçimde yönlendirmek.
@lazySingleton
class NotificationService {
  /// Uzak/yerel bildirim işlemlerini soyutlayan repository bağımlılığı.
  final NotificationRepository _repository;

  /// JWT oturum token'ını doğrulamak için kullanılan güvenli depolama.
  final FlutterSecureStorage _secureStorage;

  /// Bakım ekibi değişikliklerinde ham bildirim `type` değerini yayan controller.
  final StreamController<String> _careTeamUpdatedController =
      StreamController<String>.broadcast();

  /// Bakım ekibi değişikliklerinde yapılandırılmış payload yayan controller.
  final StreamController<NotificationPayload> _careTeamEventController =
      StreamController<NotificationPayload>.broadcast();

  /// Ön planda uyarı merkezi kapsamındaki bildirimleri yayan controller.
  final StreamController<NotificationPayload> _alertReceivedController =
      StreamController<NotificationPayload>.broadcast();

  /// Konum ve güvenli bölge durumu değişimlerini yayan controller.
  final StreamController<NotificationPayload> _locationStatusUpdatedController =
      StreamController<NotificationPayload>.broadcast();

  /// Kullanıcı uzak veya yerel bir bildirime tıkladığında tetiklenen controller.
  final StreamController<NotificationPayload> _notificationTapController =
      StreamController<NotificationPayload>.broadcast();

  /// `initialize` metodunun yalnızca bir kez çalışmasını sağlayan bayrak.
  bool _initialized = false;

  /// Mevcut oturumda FCM token'ın backend'e en az bir kez eşitlenip eşitlenmediği.
  bool _hasSyncedFcmToken = false;

  /// Uygulama oturum doğrulaması tamamlanmadan tıklanan bekleyen bildirim yükü.
  NotificationPayload? _pendingPayload;

  /// Çift tıklamayı engellemek için son işlenen bildirimin dedup anahtarı.
  String? _lastHandledTapKey;

  /// Son bildirim tıklamasının işlendiği zaman damgası.
  DateTime? _lastHandledTapAt;

  /// Aynı milisaniye içinde çakışmayı önleyen yerel bildirim sıra sayacı.
  int _localNotificationSeq = 0;

  /// Bakım ekibi üyeliği veya ana yönetici yetkisi değiştiğinde FCM `type`
  /// değerini (`ROLE_UPDATED`, `CARE_TEAM_REMOVED`, `CARE_TEAM_JOINED`) yayınlar.
  Stream<String> get onCareTeamUpdated => _careTeamUpdatedController.stream;

  /// Bakım ekibi üyeliği veya rol değişimlerinde yapılandırılmış
  /// `NotificationPayload` nesnesini yayınlar.
  Stream<NotificationPayload> get onCareTeamEvent =>
      _careTeamEventController.stream;

  /// Ön planda yeni bir uyarı (`SAFEZONE_EXIT` hatırlatma dışı,
  /// `LOCATION_LOST`, `EMERGENCY_SOS`, `MEDICATION_MISSED`) ulaştığında yayınlar.
  Stream<NotificationPayload> get onAlertReceived =>
      _alertReceivedController.stream;

  /// Ön planda konum veya güvenli bölge durum olayı (`SAFEZONE_EXIT`,
  /// `SAFEZONE_RETURN`, `LOCATION_RESTORED`) geldiğinde yayınlar.
  Stream<NotificationPayload> get onLocationStatusUpdated =>
      _locationStatusUpdatedController.stream;

  /// Kullanıcı uzak veya yerel herhangi bir bildirime tıkladığında yayınlar.
  Stream<NotificationPayload> get onNotificationTap =>
      _notificationTapController.stream;

  /// Verilen [_repository] ve [_secureStorage] ile servis örneğini oluşturur.
  NotificationService(this._repository, this._secureStorage);

  /// Bildirim dinleyicilerini ve kapalı durumdan açılış (terminated) kontrolünü
  /// idempotent biçimde başlatır.
  ///
  /// Uygulama açılışında (`main.dart`) bir kez çağrılır ve 5 adımı bağlar:
  /// 1. Token yenilenme dinleyicisi.
  /// 2. Ön planda (foreground) gelen FCM mesajları.
  /// 3. Arka plandayken FCM bildirimine tıklanma olayı.
  /// 4. Yerel bildirime (ön plan banner veya ilaç alarmı) tıklanma olayı.
  /// 5. Uygulama tamamen kapalıyken tıklanan ilk uzak veya yerel mesajın yakalanması.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // Ön planda çift banner oluşmaması için sistem sunumunu kapat.
    await _repository.configureForegroundPresentation();

    // 1. Token değişimi dinleyicisi.
    _repository.onTokenRefresh.listen(_handleTokenRefresh);

    // 2. Uygulama ön plandayken (foreground) gelen FCM mesajları.
    _repository.onForegroundMessage.listen(_handleForegroundMessage);

    // 3. Uygulama arka plandayken FCM bildirimine tıklanarak açılma.
    _repository.onMessageOpenedApp.listen(_handleRemoteNotificationClick);

    // 4. Yerel bildirime tıklanarak açılma (ön plan FCM banner veya ilaç alarmı).
    _repository.onLocalNotificationTap.listen(_handleLocalNotificationClick);

    // 5. Uygulama tamamen kapalıyken (terminated) bildirime tıklanarak açılma.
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

  /// Kullanıcı giriş yapmışsa ve bildirim izni verilmişse mevcut FCM token'ını
  /// backend ile senkronize eder.
  ///
  /// [force] değeri `false` ise aynı oturumda tekrar senkronizasyon yapılmaz.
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

  /// Çıkış (logout) veya yeni oturum durumunda token senkronizasyon bayrağını sıfırlar.
  void resetFcmSyncState() => _hasSyncedFcmToken = false;

  /// Bekleyen (henüz yönlendirilmemiş) bildirim tıklama yükünü temizler.
  void clearPendingNotification() {
    _pendingPayload = null;
  }

  /// Oturum doğrulandığında [authState] ile uyumlu bekleyen bildirim rotasını
  /// tek seferlik tüketip döndürür.
  ///
  /// Kurulum tamamlanmadıysa veya rol rota ile uyumsuzsa `null` döner.
  /// Uyumluysa uyarıyı arka planda okundu işaretler ve gerekiyorsa bakım ekibi
  /// stream'lerini bilgilendirir.
  String? consumePendingRouteIfCompatible(AuthAuthenticated authState) {
    final payload = _pendingPayload;
    if (payload == null) return null;
    _pendingPayload = null;

    if (!authState.isSetupComplete) return null;

    final route = payload.resolveRouteForRole(authState.user.role);
    if (route == null) return null;

    // Aynı payload'un hemen ardından ikinci kez işlenmesini önle.
    _lastHandledTapKey = payload.dedupKey;
    _lastHandledTapAt = DateTime.now();

    unawaited(_markAlertAsReadIfPresent(payload));

    if (payload.isCareTeamEvent) {
      Future.microtask(() => _emitCareTeam(payload));
    }

    return route;
  }

  /// Zaman damgası ve sıra sayacını birleştirerek çakışmayan pozitif 31-bit
  /// bir yerel bildirim kimliği üretir.
  int _nextNotificationId() {
    _localNotificationSeq = (_localNotificationSeq + 1) & 0x0FFFFFFF;
    return ((DateTime.now().millisecondsSinceEpoch & 0x0FFFFFFF) +
            _localNotificationSeq) &
        0x7FFFFFFF;
  }

  /// Bakım ekibi değişim olayını hem ham `type` hem de yapılandırılmış payload
  /// stream'lerine yayınlar.
  void _emitCareTeam(NotificationPayload payload) {
    if (payload.rawType.isNotEmpty) {
      _careTeamUpdatedController.add(payload.rawType);
    }
    _careTeamEventController.add(payload);
  }

  /// FCM token yenilendiğinde aktif oturum varsa [newToken] değerini backend'e
  /// günceller.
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

  /// Uygulama ön plandayken gelen FCM [message] nesnesini oturum ve rol
  /// süzgecinden geçirip ilgili stream'leri tetikler ve uygun yerel kanalda
  /// banner gösterir.
  ///
  /// `NETWORK_UPDATED` mesajı yalnızca sessiz veri yenilemesi tetikler ve
  /// kullanıcıya görünür bir banner üretmez.
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    // Oturum kapalıysa gelen ön plan bildirimlerini yoksay.
    final authState = getIt<AuthBloc>().state;
    if (authState is! AuthAuthenticated) {
      debugPrint(
        'Foreground bildirim yoksayıldı (oturum kapalı): ${message.data['type']}',
      );
      return;
    }

    // Payload'u çözümle ve kullanıcı rolüyle uyumsuz bildirimleri filtrele.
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
      // Güvenli bölge dışı: hatırlatma değilse uyarı merkezine de ekle.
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

      // Güvenli bölgeye dönüş: yalnızca durum güncelleme kanalında bilgilendir.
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

      // Konum alınamıyor: uyarı merkezi stream'i ve yüksek öncelikli kanal.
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

      // Konum tekrar alınıyor: harita/durum akışını güncelle ve bilgilendir.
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

      // Acil durum SOS: alarm kategorili ve özel titreşimli acil durum kanalı.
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

      // Kaçırılan ilaç (takipçi tarafı): uyarı merkezi + ilaç kanalı.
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

      // İlaç hatırlatıcısı (hasta tarafı): ilaç kanalıyla göster.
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

      // Yönetici rol devri: bakım ekibi stream'lerini tetikle + careTeam kanalı.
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

      // Ekibe yeni üye katılımı: bakım ekibi stream'lerini tetikle + careTeam kanalı.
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

      // Ekipten çıkarılma: bakım ekibi stream'lerini tetikle + careTeam kanalı.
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

      // Sessiz ağ güncellemesi: banner göstermeden yalnızca veri yenilemesini tetikle.
      case NotificationActionType.networkUpdated:
        _emitCareTeam(payload);

      // Tanımlanmamış tipte notification bloğu varsa genel kanaldan göster.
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

  /// Arka plandaki bir FCM [message] bildirimine tıklandığında veriyi
  /// çözümleyip [_handlePayloadTap] akışına aktarır.
  void _handleRemoteNotificationClick(RemoteMessage message) {
    debugPrint('FCM bildirime tıklandı: ${message.data}');
    if (message.data.isEmpty) return;
    _handlePayloadTap(NotificationPayload.fromMap(message.data));
  }

  /// Yerel bir bildirime tıklandığında gelen [rawPayload] JSON dizgesini
  /// ayrıştırıp [_handlePayloadTap] akışına aktarır.
  void _handleLocalNotificationClick(String rawPayload) {
    debugPrint('Yerel bildirime tıklandı: $rawPayload');
    final payload = NotificationPayload.tryFromJsonString(rawPayload);
    if (payload == null) return;
    _handlePayloadTap(payload);
  }

  /// Tıklanan [payload] için 1500 ms dedup uygular, oturum hazırsa uyarıyı
  /// okundu işaretler ve rolüne uygun rotaya güvenli biçimde yönlendirir.
  ///
  /// Oturum henüz yükleniyorsa payload [_pendingPayload] içine alınır ve giriş
  /// tamamlandığında [consumePendingRouteIfCompatible] ile tüketilir.
  void _handlePayloadTap(NotificationPayload payload) {
    final now = DateTime.now();
    // 1.5 saniye içindeki mükerrer tıklamaları yoksay.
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

  /// [payload] içinde `alertId` varsa ilgili uyarıyı backend'de okundu olarak
  /// işaretler.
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

  /// `appRouter.go` yönlendirmesini Flutter frame zamanlayıcısının güvenli
  /// fazında (`idle` veya `postFrameCallbacks`) çalıştırır.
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
