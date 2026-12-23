import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/features/location_tracking/data/services/adaptive_location_tracker_policy.dart';
import 'package:mobile/features/location_tracking/domain/usecases/log_location_usecase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// iOS arka plan gönderimleri arasında korunan son gönderim zamanının tercih anahtarı.
const String _lastSentTimestampPrefsKey = 'location_bg_last_sent_at_ms';

/// iOS arka plan uyandırmalarında ardışık gönderimler arasındaki asgari bekleme süresi.
const Duration _iosBackgroundMinGap = Duration(seconds: 60);

/// İzole arka plan servisinde JWT hasta oturumu doğrulamasının önbellek süresi.
const Duration _sessionCacheTtl = Duration(seconds: 60);

/// Hastanın konum ve pil bilgisini uygulama kapalıyken de arka planda takip edip
/// backend'e ileten servis yöneticisidir.
///
/// Android'de kalıcı bildirimli foreground service (`FOREGROUND_SERVICE_LOCATION`)
/// ve `autoStartOnBoot` ile çalışır; iOS'ta `onForeground` ve periyodik arka plan
/// uyandırma (`onIosBackground`) akışlarını yapılandırır.
class LocationBgService {
  /// Android kalıcı ön plan servisi bildiriminin kanal kimliği.
  static const String _notificationChannelId = 'location_channel';

  /// Android ön plan servisi bildiriminin benzersiz kimlik numarası.
  static const int _foregroundNotificationId = 888;

  /// Servisin aynı uygulama oturumunda tekrar yapılandırılmasını önleyen bayrak.
  static bool _isInitialized = false;

  /// Android bildirim kanalını oluşturur ve `FlutterBackgroundService`
  /// platform yapılandırmasını idempotent biçimde tamamlar.
  ///
  /// Uygulama başlangıcında (`main.dart`) bir kez çağrılır; servisin kendisi
  /// burada başlatılmaz (`autoStart: false`). Gerçek başlatma yalnızca hasta
  /// rolü ve konum izni doğrulandığında [startTrackingIfNeeded] ile yapılır.
  static Future<void> initializeService() async {
    if (_isInitialized) return;

    // Android 8+ için foreground service bildiriminin bağlanacağı düşük öncelikli kanal.
    final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
    final androidPlugin = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _notificationChannelId,
        'Hasta Konum Takibi',
        description:
            'Hastanın güvenliği için konum ve pil durumunu arka planda paylaşır.',
        importance: Importance.low,
      ),
    );

    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        autoStartOnBoot: true,
        isForegroundMode: true,
        notificationChannelId: _notificationChannelId,
        initialNotificationTitle: 'Hasta Takibi Aktif',
        initialNotificationContent:
            'Konumunuz güvenliğiniz için arka planda takip ediliyor.',
        foregroundServiceNotificationId: _foregroundNotificationId,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );

    _isInitialized = true;
  }

  /// Servis yapılandırmasını garanti eder ve henüz çalışmıyorsa arka plan konum
  /// takip servisini başlatır.
  static Future<void> startTrackingIfNeeded() async {
    await initializeService();
    final service = FlutterBackgroundService();
    final isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    }
  }

  /// Yalnızca Android/iOS platformlarında çalışan arka plan konum servisine
  /// `stop` komutu göndererek servisi güvenli biçimde sonlandırır.
  static Future<void> stopTracking() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final service = FlutterBackgroundService();
    final isRunning = await service.isRunning();
    if (isRunning) {
      service.invoke('stop');
    }
  }
}

/// Arka plan isolate giriş noktası; konum, pil, bağlantı ve periyodik yoklama
/// akışlarının tamamını izole bellek alanında orkestre eder.
///
/// Ana Flutter UI isolate'ından tamamen bağımsız çalıştığı için kendi `.env`
/// yüklemesini ve hafifletilmiş `bgGetIt` bağımlılık kurulumunu yapar.
/// Gönderim şartları [AdaptiveLocationTrackerPolicy] tarafından belirlenir ve
/// şu 5 tetikleyiciden biri gerçekleştiğinde sunucuya konum iletilir:
/// 1. Servis ilk açıldığında alınan başlangıç konumu.
/// 2. GPS akışından gelen gerçek hareket (veya throttle bitiminde trailing flush).
/// 3. İnternet bağlantısı geri geldiğinde bekleyen/taze konum.
/// 4. Şarj durumu değiştiğinde (30 sn debounce sonrası) sıfır GPS maliyetiyle.
/// 5. 2 dakikalık bakım zamanlayıcısında heartbeat süresi dolduğunda.
@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();

  // Aktif GPS konum akışı aboneliği.
  StreamSubscription<Position>? positionSubscription;

  // Cihaz GPS servisinin açılıp kapanmasını izleyen abonelik.
  StreamSubscription<ServiceStatus>? serviceStatusSubscription;

  // Şarj/deşarj durumu değişimlerini dinleyen abonelik.
  StreamSubscription<BatteryState>? batteryStateSubscription;

  // Ağ bağlantısı (Wi-Fi/mobil/çevrimdışı) değişimlerini dinleyen abonelik.
  StreamSubscription<List<ConnectivityResult>>? connectivitySubscription;

  // Hareketsiz moda geçiş ve heartbeat kontrolünü yürüten periyodik zamanlayıcı.
  Timer? maintenanceTimer;

  // Throttle nedeniyle ertelenen gerçek hareketin gönderim zamanlayıcısı.
  Timer? trailingFlushTimer;

  // Servisin durdurulduğunu işaretleyen yaşam döngüsü bayrağı.
  bool isStopped = false;

  // Aynı anda birden fazla HTTP gönderiminin çakışmasını önleyen kilit.
  bool isSending = false;

  // Heartbeat gönderiminin devam ettiğini belirten kilit.
  bool isHeartbeatInFlight = false;

  // Cihazdan alınan veya başarıyla gönderilen en son konum kaydı.
  Position? lastKnownPosition;

  // Ağ yokluğu, hata veya throttle nedeniyle bellekte bekletilen konum.
  Position? pendingPosition;

  // Eski async stream yeniden başlatmalarını elemek için nesil sayacı.
  int streamEpoch = 0;

  // Halihazırda dinlenen GPS akışının güç modu.
  TrackingPowerMode? activeStreamMode;

  // Halihazırda dinlenen GPS akışının düşük pil profilinde olup olmadığı.
  bool activeStreamLowBattery = false;

  // Son hasta oturumu doğrulamasının yapıldığı zaman damgası.
  DateTime? lastSessionVerifiedAt;

  // Önbellekte tutulan son oturum geçerlilik sonucu.
  bool cachedSessionValid = false;

  // Tüm abonelik ve zamanlayıcıları kapatıp arka plan servisini güvenli biçimde sonlandırır.
  Future<void> stopAll() async {
    if (isStopped) return;
    isStopped = true;
    trailingFlushTimer?.cancel();
    maintenanceTimer?.cancel();
    await positionSubscription?.cancel();
    await serviceStatusSubscription?.cancel();
    await batteryStateSubscription?.cancel();
    await connectivitySubscription?.cancel();
    await service.stopSelf();
  }

  service.on('stop').listen((_) => unawaited(stopAll()));

  // İzole alanda ortam değişkenlerini ve hafifletilmiş DI container'ını hazırla.
  await dotenv.load(fileName: '.env');
  if (!bgGetIt.isRegistered<LogLocationUseCase>()) {
    configureBackgroundDependencies();
  }

  // Oturum JWT doğrulaması için arka plan secure storage örneği.
  final secureStorage = bgGetIt<FlutterSecureStorage>();

  // Aktif bir hasta oturumu olup olmadığını 60 sn önbellekle doğrular.
  Future<bool> isSessionActive({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        lastSessionVerifiedAt != null &&
        now.difference(lastSessionVerifiedAt!) < _sessionCacheTtl) {
      return cachedSessionValid;
    }
    cachedSessionValid = await _isActivePatientSession(secureStorage);
    lastSessionVerifiedAt = now;
    return cachedSessionValid;
  }

  // Aktif hasta oturumu yoksa servisi hiç GPS açmadan hemen sonlandır.
  if (!await isSessionActive(forceRefresh: true)) {
    debugPrint(
      'LocationBgService: Aktif hasta oturumu yok, servis durduruluyor.',
    );
    await stopAll();
    return;
  }

  // Arka plan isolate'ından çözümlenen konum, pil, bağlantı ve karar nesneleri.
  final logLocation = bgGetIt<LogLocationUseCase>();
  final battery = bgGetIt<Battery>();
  final connectivity = bgGetIt<Connectivity>();
  final policy = AdaptiveLocationTrackerPolicy();

  // Cihazda en az bir ağ taşıyıcısının (Wi-Fi/mobil vb.) etkin olup olmadığını kontrol eder.
  Future<bool> hasNetworkTransport() async {
    try {
      final results = await connectivity.checkConnectivity();
      return !(results.isNotEmpty &&
          results.every((r) => r == ConnectivityResult.none));
    } catch (_) {
      return true;
    }
  }

  // Son başarılı gönderim zamanını iOS background fetch ile paylaşmak için diske yazar.
  Future<void> persistLastSentTimestamp(DateTime now) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _lastSentTimestampPrefsKey,
        now.millisecondsSinceEpoch,
      );
    } catch (_) {}
  }

  // Önce canlı GPS okuması dener; zaman aşımı veya hata olursa son bilinen konuma düşer.
  Future<Position?> resolveBestPosition({
    required LocationAccuracy accuracy,
    required Duration timeLimit,
  }) async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          timeLimit: timeLimit,
        ),
      );
    } catch (_) {
      try {
        return (await Geolocator.getLastKnownPosition()) ?? lastKnownPosition;
      } catch (_) {
        return lastKnownPosition;
      }
    }
  }

  // Birbirini çağıran yerel fonksiyonların önceden bildirimi.
  late Future<void> Function(
    TrackingPowerMode mode, {
    bool forceRestart,
  })
  startPositionStream;
  late Future<void> Function(
    Position position, {
    bool fromBatteryEvent,
  })
  sendSample;
  late void Function(Position position, Duration delay) scheduleTrailingFlush;

  // Throttle süresinin bitiminde bekleyen konumu politika üzerinden yeniden değerlendirip gönderir.
  Future<void> flushPendingPosition() async {
    if (isStopped || pendingPosition == null || isSending) return;
    final candidate = pendingPosition!;
    final decision = policy.evaluatePosition(
      _toSample(candidate),
      DateTime.now(),
    );
    if (decision.shouldSend) {
      pendingPosition = null;
      await sendSample(candidate);
    } else if (decision.trailingFlushDelay != null) {
      scheduleTrailingFlush(candidate, decision.trailingFlushDelay!);
    }
  }

  // Gerçek hareket kaybolmasın diye konumu [delay] kadar sonra kuyruktan göndermek üzere planlar.
  scheduleTrailingFlush = (Position position, Duration delay) {
    pendingPosition = position;
    trailingFlushTimer?.cancel();
    trailingFlushTimer = Timer(delay, () => unawaited(flushPendingPosition()));
  };

  // Konum ve güncel pil bilgisini oturum/ağ kontrollerinden geçirip backend'e gönderir.
  sendSample =
      (
        Position position, {
        bool fromBatteryEvent = false,
      }) async {
        if (isStopped) return;
        // Başka bir gönderim sürüyorsa yeni konumu beklemeye al.
        if (isSending) {
          if (!fromBatteryEvent) {
            pendingPosition = position;
          }
          return;
        }

        if (!await isSessionActive()) {
          await stopAll();
          return;
        }

        // İnternet yoksa ağı yormadan backoff başlat ve konumu bellekte beklet.
        if (!await hasNetworkTransport()) {
          if (!fromBatteryEvent) {
            pendingPosition = position;
          }
          policy.markSendFailed(DateTime.now());
          debugPrint(
            'LocationBgService: İnternet yok, konum bellekte bekletiliyor.',
          );
          return;
        }

        isSending = true;
        try {
          // Her gönderimde güncel pil yüzdesi ve şarj durumunu ekle; profil değişirse stream'i yenile.
          final batteryInfo = await _readBattery(battery);
          final batteryProfileChanged = policy.updateBatteryState(
            level: batteryInfo.level,
            isCharging: batteryInfo.charging,
          );
          if (batteryProfileChanged) {
            unawaited(
              startPositionStream(policy.currentMode, forceRestart: true),
            );
          }

          final result = await logLocation(
            LogLocationParams(
              latitude: position.latitude,
              longitude: position.longitude,
              accuracy: position.accuracy,
              batteryLevel: batteryInfo.level,
              isCharging: batteryInfo.charging,
            ),
          );

          final now = DateTime.now();
          await result.fold(
            (f) async {
              policy.markSendFailed(now);
              if (!fromBatteryEvent) {
                pendingPosition = position;
              }
              debugPrint('Konum gönderilemedi: ${f.message}');
              // Token geçersizleştiyse oturumu tazeleyip gerekirse servisi durdur.
              if (f is UnauthorizedFailure &&
                  !await isSessionActive(forceRefresh: true)) {
                await stopAll();
              }
            },
            (_) async {
              lastKnownPosition = position;
              if (pendingPosition == position) {
                pendingPosition = null;
                trailingFlushTimer?.cancel();
              }
              policy.markSendSucceeded(
                now,
                sample: _toSample(position),
                batteryLevel: batteryInfo.level,
                isCharging: batteryInfo.charging,
                fromBatteryEvent: fromBatteryEvent,
              );
              unawaited(persistLastSentTimestamp(now));
              debugPrint('Konum ve pil bilgisi gönderildi.');
            },
          );
        } catch (e) {
          policy.markSendFailed(DateTime.now());
          if (!fromBatteryEvent) {
            pendingPosition = position;
          }
          debugPrint('Konum gönderim hatası: $e');
        } finally {
          isSending = false;
          // Gönderim sırasında daha yeni bir konum geldiyse kısa gecikmeyle kuyruktan gönder.
          if (!isStopped &&
              pendingPosition != null &&
              pendingPosition != position) {
            scheduleTrailingFlush(pendingPosition!, const Duration(seconds: 2));
          }
        }
      };

  // GPS stream'inden gelen her konumu politika motoruna sokup mod geçişi veya gönderim kararı alır.
  Future<void> handlePosition(Position position) async {
    if (isStopped) return;
    lastKnownPosition = position;

    final decision = policy.evaluatePosition(
      _toSample(position),
      DateTime.now(),
    );
    // Hedef güç modu değiştiyse GPS stream ayarlarını yeni profile güncelle.
    if (decision.desiredMode != policy.currentMode) {
      unawaited(startPositionStream(decision.desiredMode, forceRestart: false));
    }
    if (decision.shouldSend) {
      if (isSending) {
        pendingPosition = position;
      } else {
        pendingPosition = null;
        trailingFlushTimer?.cancel();
        await sendSample(position);
      }
    } else if (decision.trailingFlushDelay != null) {
      scheduleTrailingFlush(position, decision.trailingFlushDelay!);
    }
  }

  // İstenen [mode] ve mevcut pil profiline göre GPS akışını başlatır veya yeniden kurar.
  startPositionStream =
      (
        TrackingPowerMode mode, {
        bool forceRestart = false,
      }) async {
        if (isStopped) return;
        final lowBattery = policy.isLowBatteryMode;
        if (!forceRestart &&
            activeStreamMode == mode &&
            activeStreamLowBattery == lowBattery &&
            positionSubscription != null) {
          return;
        }

        // Çakışan asenkron çağrılardan yalnızca en güncel epoch'un abonelik açmasını sağla.
        final epoch = ++streamEpoch;
        policy.setMode(mode);
        final previousSubscription = positionSubscription;
        positionSubscription = null;
        await previousSubscription?.cancel();

        if (isStopped || epoch != streamEpoch) return;

        activeStreamMode = mode;
        activeStreamLowBattery = lowBattery;
        positionSubscription =
            Geolocator.getPositionStream(
              locationSettings: _locationSettings(
                mode,
                isLowBattery: lowBattery,
              ),
            ).listen(
              handlePosition,
              onError: (Object error) {
                debugPrint('LocationBgService konum stream hatası: $error');
              },
              cancelOnError: false,
            );
      };

  // Başlangıç pil profilini yükle.
  final initialBattery = await _readBattery(battery);
  policy.updateBatteryState(
    level: initialBattery.level,
    isCharging: initialBattery.charging,
  );

  // Tetikleyici 1: Servis başladığında ilk konumu stream beklemeden hemen gönder.
  final initialPosition = await resolveBestPosition(
    accuracy: policy.isLowBatteryMode
        ? LocationAccuracy.medium
        : LocationAccuracy.high,
    timeLimit: const Duration(seconds: 12),
  );
  if (initialPosition != null) {
    lastKnownPosition = initialPosition;
    await sendSample(initialPosition);
  }

  await startPositionStream(TrackingPowerMode.active, forceRestart: true);

  // GPS kapatılıp tekrar açılırsa konum akışını otomatik olarak yeniden başlat.
  serviceStatusSubscription = Geolocator.getServiceStatusStream().listen(
    (status) {
      if (!isStopped && status == ServiceStatus.enabled) {
        unawaited(startPositionStream(policy.currentMode, forceRestart: true));
      }
    },
    onError: (Object error) {
      debugPrint('LocationBgService servis durum stream hatası: $error');
    },
  );

  // Tetikleyici 3: İnternet bağlantısı geri geldiğinde backoff'u sıfırla ve bekleyen/taze konumu gönder.
  connectivitySubscription = connectivity.onConnectivityChanged.listen((
    results,
  ) async {
    if (isStopped) return;
    if (results.any((r) => r != ConnectivityResult.none)) {
      policy.resetFailureBackoff();
      if (pendingPosition != null) {
        final freshPos = await resolveBestPosition(
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 8),
        );
        await sendSample(freshPos ?? pendingPosition!);
      } else if (lastKnownPosition != null &&
          policy.shouldSendHeartbeat(DateTime.now())) {
        final freshPos = await resolveBestPosition(
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 8),
        );
        await sendSample(freshPos ?? lastKnownPosition!);
      }
    }
  });

  // Tetikleyici 4: Şarj durumu değiştiğinde sıfır GPS maliyetiyle son bilinen konum ve pili gönder.
  batteryStateSubscription = battery.onBatteryStateChanged.listen((
    state,
  ) async {
    if (isStopped) return;
    final isCharging =
        state == BatteryState.charging || state == BatteryState.full;
    int? currentLevel;
    try {
      final rawLevel = await battery.batteryLevel;
      if (rawLevel >= 0 && rawLevel <= 100) {
        currentLevel = rawLevel;
      }
    } catch (_) {}
    final batteryProfileChanged = policy.updateBatteryState(
      level: currentLevel,
      isCharging: isCharging,
    );
    if (batteryProfileChanged) {
      unawaited(startPositionStream(policy.currentMode, forceRestart: true));
    }

    if (lastKnownPosition == null) return;
    if (policy.shouldSendBatteryStateChange(
      isCharging: isCharging,
      now: DateTime.now(),
    )) {
      await sendSample(lastKnownPosition!, fromBatteryEvent: true);
    }
  });

  // Tetikleyici 5: Her 2 dakikada hareketsiz güç modunu denetle ve heartbeat süresi dolduysa konum gönder.
  maintenanceTimer = Timer.periodic(const Duration(minutes: 2), (_) async {
    if (isStopped) return;
    final now = DateTime.now();

    final idleMode = policy.evaluateIdleMode(now);
    if (idleMode != policy.currentMode) {
      await startPositionStream(idleMode, forceRestart: false);
    }

    if (!isHeartbeatInFlight && policy.shouldSendHeartbeat(now)) {
      if (!await hasNetworkTransport()) {
        pendingPosition ??= lastKnownPosition;
        policy.markSendFailed(now);
        return;
      }

      isHeartbeatInFlight = true;
      try {
        final pos = await resolveBestPosition(
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 10),
        );
        if (pos != null) {
          await sendSample(pos);
        }
      } finally {
        isHeartbeatInFlight = false;
      }
    }
  });
}

/// iOS arka plan yenileme (background fetch) uyandırmalarında çalışan giriş noktasıdır.
///
/// Aktif hasta oturumu varsa, son gönderimden bu yana en az [_iosBackgroundMinGap]
/// (60 sn) geçtiyse ve ağ bağlantısı mevcutsa tek seferlik konum ve pil verisini
/// backend'e gönderir; başarılı olursa zaman damgasını diske kaydeder.
@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
    if (!bgGetIt.isRegistered<LogLocationUseCase>()) {
      configureBackgroundDependencies();
    }

    final secureStorage = bgGetIt<FlutterSecureStorage>();
    if (!await _isActivePatientSession(secureStorage)) {
      return true;
    }

    // Ardışık arka plan uyandırmalarında gereksiz gönderimleri 60 sn ile sınırla.
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSentMs = prefs.getInt(_lastSentTimestampPrefsKey);
      if (lastSentMs != null) {
        final elapsed = DateTime.now().difference(
          DateTime.fromMillisecondsSinceEpoch(lastSentMs),
        );
        if (elapsed < _iosBackgroundMinGap) {
          return true;
        }
      }
    } catch (_) {}

    // Çevrimdışıyken GPS harcamadan çık.
    try {
      final results = await bgGetIt<Connectivity>().checkConnectivity();
      if (results.isNotEmpty &&
          results.every((r) => r == ConnectivityResult.none)) {
        return true;
      }
    } catch (_) {}

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      position = await Geolocator.getLastKnownPosition();
    }

    if (position == null) return true;

    final batteryInfo = await _readBattery(bgGetIt<Battery>());

    final result = await bgGetIt<LogLocationUseCase>()(
      LogLocationParams(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        batteryLevel: batteryInfo.level,
        isCharging: batteryInfo.charging,
      ),
    );

    if (result.isRight()) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
          _lastSentTimestampPrefsKey,
          DateTime.now().millisecondsSinceEpoch,
        );
      } catch (_) {}
    }
  } catch (e) {
    debugPrint('onIosBackground hatası: $e');
  }

  return true;
}

/// `geolocator` [position] nesnesini politika motorunun kullandığı
/// [LocationSample] modeline dönüştürür.
LocationSample _toSample(Position position) {
  return LocationSample(
    latitude: position.latitude,
    longitude: position.longitude,
    accuracy: position.accuracy,
    speed: position.speed,
  );
}

/// Verilen [battery] servisinden geçerli pil yüzdesini (`0-100`) ve şarj
/// durumunu güvenli biçimde okur.
Future<({int? level, bool? charging})> _readBattery(Battery battery) async {
  int? level;
  bool? charging;
  try {
    final rawLevel = await battery.batteryLevel;
    if (rawLevel >= 0 && rawLevel <= 100) {
      level = rawLevel;
    }
    final state = await battery.batteryState;
    charging = state == BatteryState.charging || state == BatteryState.full;
  } catch (e) {
    debugPrint('LocationBgService pil okunamadı: $e');
  }
  return (level: level, charging: charging);
}

/// [secureStorage] içindeki `jwt_token` kaydını çözümleyerek aktif oturumun
/// `patient` (veya enum kodu `0`) rolüne ait olup olmadığını doğrular.
Future<bool> _isActivePatientSession(
  FlutterSecureStorage secureStorage,
) async {
  try {
    final token = await secureStorage.read(key: 'jwt_token');
    if (token == null || token.isEmpty) return false;

    const roleClaimKey =
        'http://schemas.microsoft.com/ws/2008/06/identity/claims/role';
    final payload = JwtDecoder.decode(token);
    final rawRole = (payload[roleClaimKey] ?? payload['role'] ?? '')
        .toString()
        .toLowerCase();
    return rawRole == 'patient' || rawRole == '0';
  } catch (_) {
    return false;
  }
}

/// Verilen [mode] ve [isLowBattery] durumuna göre platforma özgü GPS doğruluk,
/// mesafe filtresi ve örnekleme aralığı ayarlarını döndürür.
LocationSettings _locationSettings(
  TrackingPowerMode mode, {
  bool isLowBattery = false,
}) {
  final LocationAccuracy accuracy;
  final int androidDistanceFilter;
  final Duration androidInterval;
  final int iosDistanceFilter;
  final ActivityType iosActivityType;

  switch (mode) {
    case TrackingPowerMode.active:
      if (isLowBattery) {
        // Aktif + düşük pil: orta doğruluk, 35m filtre, 30sn aralık.
        accuracy = LocationAccuracy.medium;
        androidDistanceFilter = 35;
        androidInterval = const Duration(seconds: 30);
        iosDistanceFilter = 35;
        iosActivityType = ActivityType.other;
      } else {
        // Aktif + normal pil: yüksek doğruluk, 25m filtre, 15sn aralık.
        accuracy = LocationAccuracy.high;
        androidDistanceFilter = 25;
        androidInterval = const Duration(seconds: 15);
        iosDistanceFilter = 25;
        iosActivityType = ActivityType.otherNavigation;
      }
    case TrackingPowerMode.stationary:
      // Sabit mod: orta doğruluk, Android 40m/60sn, iOS 50m.
      accuracy = LocationAccuracy.medium;
      androidDistanceFilter = 40;
      androidInterval = const Duration(seconds: 60);
      iosDistanceFilter = 50;
      iosActivityType = ActivityType.other;
    case TrackingPowerMode.deepStationary:
      // Derin sabit mod: orta doğruluk, Android 50m/60sn, iOS 100m.
      accuracy = LocationAccuracy.medium;
      androidDistanceFilter = 50;
      androidInterval = const Duration(seconds: 60);
      iosDistanceFilter = 100;
      iosActivityType = ActivityType.other;
  }

  if (Platform.isAndroid) {
    return AndroidSettings(
      accuracy: accuracy,
      distanceFilter: androidDistanceFilter,
      intervalDuration: androidInterval,
    );
  }
  if (Platform.isIOS) {
    return AppleSettings(
      accuracy: accuracy,
      distanceFilter: iosDistanceFilter,
      activityType: iosActivityType,
      pauseLocationUpdatesAutomatically: false,
      allowBackgroundLocationUpdates: true,
      showBackgroundLocationIndicator: true,
    );
  }
  return LocationSettings(
    accuracy: accuracy,
    distanceFilter: androidDistanceFilter,
  );
}
