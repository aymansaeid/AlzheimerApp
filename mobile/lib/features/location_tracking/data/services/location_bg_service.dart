import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:battery_plus/battery_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/features/location_tracking/data/services/adaptive_location_tracker_policy.dart';
import 'package:mobile/features/location_tracking/domain/usecases/log_location_usecase.dart';

class LocationBgService {
  static const String _notificationChannelId = 'location_channel';
  static const int _foregroundNotificationId = 888;
  static bool _isInitialized = false;

  static Future<void> initializeService() async {
    if (_isInitialized) return;

    final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
    final androidPlugin =
        flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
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

  static Future<void> startTrackingIfNeeded() async {
    await initializeService();
    final service = FlutterBackgroundService();
    final isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    }
  }

  static Future<void> stopTracking() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final service = FlutterBackgroundService();
    final isRunning = await service.isRunning();
    if (isRunning) {
      service.invoke('stop');
    }
  }
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();

  StreamSubscription<Position>? positionSubscription;
  StreamSubscription<ServiceStatus>? serviceStatusSubscription;
  StreamSubscription<BatteryState>? batteryStateSubscription;
  Timer? maintenanceTimer;
  bool isStopped = false;
  bool isSending = false;
  Position? lastKnownPosition;

  Future<void> stopAll() async {
    if (isStopped) return;
    isStopped = true;
    await positionSubscription?.cancel();
    await serviceStatusSubscription?.cancel();
    await batteryStateSubscription?.cancel();
    maintenanceTimer?.cancel();
    await service.stopSelf();
  }

  service.on('stop').listen((_) => unawaited(stopAll()));

  await dotenv.load(fileName: '.env');
  if (!bgGetIt.isRegistered<LogLocationUseCase>()) {
    configureBackgroundDependencies();
  }

  final secureStorage = bgGetIt<FlutterSecureStorage>();
  if (!await _isActivePatientSession(secureStorage)) {
    debugPrint(
      'LocationBgService: Aktif hasta oturumu yok, servis durduruluyor.',
    );
    await stopAll();
    return;
  }

  final logLocation = bgGetIt<LogLocationUseCase>();
  final battery = bgGetIt<Battery>();
  final policy = AdaptiveLocationTrackerPolicy();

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

  Future<void> sendSample(
    Position position, {
    bool fromBatteryEvent = false,
  }) async {
    if (isStopped || isSending) return;

    if (!await _isActivePatientSession(secureStorage)) {
      await stopAll();
      return;
    }

    isSending = true;
    try {
      final batteryInfo = await _readBattery(battery);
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
      result.fold(
        (f) {
          policy.markSendFailed(now);
          debugPrint('Konum gönderilemedi: ${f.message}');
        },
        (_) {
          lastKnownPosition = position;
          policy.markSendSucceeded(
            now,
            sample: _toSample(position),
            isCharging: batteryInfo.charging,
            fromBatteryEvent: fromBatteryEvent,
          );
          debugPrint('Konum ve pil bilgisi gönderildi.');
        },
      );
    } catch (e) {
      policy.markSendFailed(DateTime.now());
      debugPrint('Konum gönderim hatası: $e');
    } finally {
      isSending = false;
    }
  }

  late Future<void> Function(TrackingPowerMode mode) startPositionStream;

  Future<void> handlePosition(Position position) async {
    if (isStopped) return;
    lastKnownPosition = position;

    final decision = policy.evaluatePosition(
      _toSample(position),
      DateTime.now(),
    );
    if (decision.desiredMode != policy.currentMode) {
      unawaited(startPositionStream(decision.desiredMode));
    }
    if (decision.shouldSend) {
      await sendSample(position);
    }
  }

  startPositionStream = (TrackingPowerMode mode) async {
    if (isStopped) return;
    policy.setMode(mode);
    await positionSubscription?.cancel();
    positionSubscription = Geolocator.getPositionStream(
      locationSettings: _locationSettings(mode),
    ).listen(
      handlePosition,
      onError: (Object error) {
        debugPrint('LocationBgService konum stream hatası: $error');
      },
      cancelOnError: false,
    );
  };

  // Servis başladığında ilk konumu beklemeden gönder
  final initialPosition = await resolveBestPosition(
    accuracy: LocationAccuracy.high,
    timeLimit: const Duration(seconds: 12),
  );
  if (initialPosition != null) {
    lastKnownPosition = initialPosition;
    await sendSample(initialPosition);
  }

  await startPositionStream(TrackingPowerMode.active);

  // GPS kapatılıp tekrar açılırsa stream'i otomatik yenile
  serviceStatusSubscription = Geolocator.getServiceStatusStream().listen(
    (status) {
      if (!isStopped && status == ServiceStatus.enabled) {
        unawaited(startPositionStream(policy.currentMode));
      }
    },
    onError: (Object error) {
      debugPrint('LocationBgService servis durum stream hatası: $error');
    },
  );

  // Şarj durumu değiştiğinde sıfır GPS maliyetiyle son bilinen konum + pil gönder
  batteryStateSubscription = battery.onBatteryStateChanged.listen((state) async {
    if (isStopped || lastKnownPosition == null) return;
    final isCharging =
        state == BatteryState.charging || state == BatteryState.full;
    if (policy.shouldSendBatteryStateChange(
      isCharging: isCharging,
      now: DateTime.now(),
    )) {
      await sendSample(lastKnownPosition!, fromBatteryEvent: true);
    }
  });

  // Sabit durumda düşük güç moduna geçiş ve periyodik yoklama (heartbeat)
  maintenanceTimer = Timer.periodic(const Duration(minutes: 2), (_) async {
    if (isStopped) return;
    final now = DateTime.now();

    if (policy.shouldDowngradeToStationary(now)) {
      await startPositionStream(TrackingPowerMode.stationary);
    }

    if (policy.shouldSendHeartbeat(now)) {
      final pos = await resolveBestPosition(
        accuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );
      if (pos != null) {
        await sendSample(pos);
      }
    }
  });
}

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

    await bgGetIt<LogLocationUseCase>()(
      LogLocationParams(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        batteryLevel: batteryInfo.level,
        isCharging: batteryInfo.charging,
      ),
    );
  } catch (e) {
    debugPrint('onIosBackground hatası: $e');
  }

  return true;
}

LocationSample _toSample(Position position) {
  return LocationSample(
    latitude: position.latitude,
    longitude: position.longitude,
    accuracy: position.accuracy,
    speed: position.speed,
  );
}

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

Future<bool> _isActivePatientSession(
  FlutterSecureStorage secureStorage,
) async {
  try {
    final token = await secureStorage.read(key: 'jwt_token');
    if (token == null || token.isEmpty) return false;

    const roleClaimKey =
        'http://schemas.microsoft.com/ws/2008/06/identity/claims/role';
    final payload = JwtDecoder.decode(token);
    final rawRole =
        (payload[roleClaimKey] ?? payload['role'] ?? '')
            .toString()
            .toLowerCase();
    return rawRole == 'patient' || rawRole == '0';
  } catch (_) {
    return false;
  }
}

LocationSettings _locationSettings(TrackingPowerMode mode) {
  final accuracy = mode == TrackingPowerMode.active
      ? LocationAccuracy.high
      : LocationAccuracy.medium;
  final interval = mode == TrackingPowerMode.active
      ? const Duration(seconds: 15)
      : const Duration(seconds: 45);

  if (Platform.isAndroid) {
    return AndroidSettings(
      accuracy: accuracy,
      distanceFilter: 25,
      intervalDuration: interval,
    );
  }
  if (Platform.isIOS) {
    return AppleSettings(
      accuracy: accuracy,
      distanceFilter: 25,
      activityType: ActivityType.other,
      pauseLocationUpdatesAutomatically: false,
      allowBackgroundLocationUpdates: true,
      showBackgroundLocationIndicator: true,
    );
  }
  return LocationSettings(
    accuracy: accuracy,
    distanceFilter: 25,
  );
}
