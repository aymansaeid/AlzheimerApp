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

const String _lastSentTimestampPrefsKey = 'location_bg_last_sent_at_ms';
const Duration _iosBackgroundMinGap = Duration(seconds: 60);
const Duration _sessionCacheTtl = Duration(seconds: 60);

class LocationBgService {
  static const String _notificationChannelId = 'location_channel';
  static const int _foregroundNotificationId = 888;
  static bool _isInitialized = false;

  static Future<void> initializeService() async {
    if (_isInitialized) return;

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
  StreamSubscription<List<ConnectivityResult>>? connectivitySubscription;
  Timer? maintenanceTimer;
  Timer? trailingFlushTimer;
  bool isStopped = false;
  bool isSending = false;
  bool isHeartbeatInFlight = false;
  Position? lastKnownPosition;
  Position? pendingPosition;
  int streamEpoch = 0;
  TrackingPowerMode? activeStreamMode;
  bool activeStreamLowBattery = false;
  DateTime? lastSessionVerifiedAt;
  bool cachedSessionValid = false;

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

  await dotenv.load(fileName: '.env');
  if (!bgGetIt.isRegistered<LogLocationUseCase>()) {
    configureBackgroundDependencies();
  }

  final secureStorage = bgGetIt<FlutterSecureStorage>();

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

  if (!await isSessionActive(forceRefresh: true)) {
    debugPrint(
      'LocationBgService: Aktif hasta oturumu yok, servis durduruluyor.',
    );
    await stopAll();
    return;
  }

  final logLocation = bgGetIt<LogLocationUseCase>();
  final battery = bgGetIt<Battery>();
  final connectivity = bgGetIt<Connectivity>();
  final policy = AdaptiveLocationTrackerPolicy();

  Future<bool> hasNetworkTransport() async {
    try {
      final results = await connectivity.checkConnectivity();
      return !(results.isNotEmpty &&
          results.every((r) => r == ConnectivityResult.none));
    } catch (_) {
      return true;
    }
  }

  Future<void> persistLastSentTimestamp(DateTime now) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _lastSentTimestampPrefsKey,
        now.millisecondsSinceEpoch,
      );
    } catch (_) {}
  }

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

  scheduleTrailingFlush = (Position position, Duration delay) {
    pendingPosition = position;
    trailingFlushTimer?.cancel();
    trailingFlushTimer = Timer(delay, () => unawaited(flushPendingPosition()));
  };

  sendSample =
      (
        Position position, {
        bool fromBatteryEvent = false,
      }) async {
        if (isStopped) return;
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
          if (!isStopped &&
              pendingPosition != null &&
              pendingPosition != position) {
            scheduleTrailingFlush(pendingPosition!, const Duration(seconds: 2));
          }
        }
      };

  Future<void> handlePosition(Position position) async {
    if (isStopped) return;
    lastKnownPosition = position;

    final decision = policy.evaluatePosition(
      _toSample(position),
      DateTime.now(),
    );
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

  // Başlangıç pil profilini yükle
  final initialBattery = await _readBattery(battery);
  policy.updateBatteryState(
    level: initialBattery.level,
    isCharging: initialBattery.charging,
  );

  // Servis başladığında ilk konumu beklemeden gönder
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

  // GPS kapatılıp tekrar açılırsa stream'i otomatik yenile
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

  // İnternet bağlantısı geri geldiğinde backoff'u sıfırla ve taze konumu gönder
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

  // Şarj durumu değiştiğinde sıfır GPS maliyetiyle son bilinen konum + pil gönder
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

  // Sabit durumda kademeli düşük güç moduna geçiş ve periyodik yoklama (heartbeat)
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
    final rawRole = (payload[roleClaimKey] ?? payload['role'] ?? '')
        .toString()
        .toLowerCase();
    return rawRole == 'patient' || rawRole == '0';
  } catch (_) {
    return false;
  }
}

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
        accuracy = LocationAccuracy.medium;
        androidDistanceFilter = 35;
        androidInterval = const Duration(seconds: 30);
        iosDistanceFilter = 35;
        iosActivityType = ActivityType.other;
      } else {
        accuracy = LocationAccuracy.high;
        androidDistanceFilter = 25;
        androidInterval = const Duration(seconds: 15);
        iosDistanceFilter = 25;
        iosActivityType = ActivityType.otherNavigation;
      }
    case TrackingPowerMode.stationary:
      accuracy = LocationAccuracy.medium;
      androidDistanceFilter = 40;
      androidInterval = const Duration(seconds: 60);
      iosDistanceFilter = 50;
      iosActivityType = ActivityType.other;
    case TrackingPowerMode.deepStationary:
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
