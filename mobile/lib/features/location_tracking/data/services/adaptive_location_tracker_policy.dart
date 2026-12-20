import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Power/accuracy profile for background location streaming.
enum TrackingPowerMode { deepStationary, stationary, active }

/// Lightweight platform-independent location sample evaluated by
/// [AdaptiveLocationTrackerPolicy].
class LocationSample {
  final double latitude;
  final double longitude;
  final double accuracy;
  final double speed;

  const LocationSample({
    required this.latitude,
    required this.longitude,
    this.accuracy = 0.0,
    this.speed = 0.0,
  });

  LatLng get latLng => LatLng(latitude, longitude);
}

/// Result of evaluating a [LocationSample] against movement, accuracy,
/// and throttling rules.
class LocationDecision {
  final bool shouldSend;
  final TrackingPowerMode desiredMode;
  final bool isRealMovement;
  final String? skipReason;
  final Duration? trailingFlushDelay;

  const LocationDecision({
    required this.shouldSend,
    required this.desiredMode,
    required this.isRealMovement,
    this.skipReason,
    this.trailingFlushDelay,
  });
}

/// Encapsulates battery-aware movement detection (both walking and vehicle/taxi),
/// indoor GPS drift filtering, failure-safe exponential backoff, trailing-edge
/// flush scheduling, and multi-tier heartbeat cadence.
class AdaptiveLocationTrackerPolicy {
  final double maxAcceptableAccuracyMeters;
  final double minMovementDistanceMeters;
  final double lowBatteryMinMovementDistanceMeters;
  final double stationaryWakeDistanceMeters;
  final double vehicleWakeMinDistanceMeters;
  final double largeJumpDistanceMeters;
  final double vehicleSpeedThresholdMps;
  final Duration normalSendThrottle;
  final Duration fastSendThrottle;
  final Duration lowBatteryNormalSendThrottle;
  final Duration lowBatteryFastSendThrottle;
  final Duration initialFailedSendCooldown;
  final Duration maxFailedSendCooldown;
  final Duration stationaryInactivityDuration;
  final Duration deepStationaryInactivityDuration;
  final Duration heartbeatInterval;
  final Duration deepStationaryHeartbeatInterval;
  final Duration lowBatteryHeartbeatInterval;
  final Duration batteryStateDebounce;
  final int lowBatteryThresholdPercent;

  static const Distance _distance = Distance();

  TrackingPowerMode _currentMode = TrackingPowerMode.active;
  DateTime? _lastSuccessfulSendAt;
  DateTime? _lastFailedSendAt;
  DateTime? _lastMovementAt;
  LocationSample? _lastSentSample;
  bool? _lastReportedCharging;
  DateTime? _lastBatteryEventSentAt;
  int _consecutiveFailures = 0;
  int? _batteryLevel;
  bool? _isCharging;

  AdaptiveLocationTrackerPolicy({
    this.maxAcceptableAccuracyMeters = 80.0,
    this.minMovementDistanceMeters = 25.0,
    this.lowBatteryMinMovementDistanceMeters = 40.0,
    this.stationaryWakeDistanceMeters = 40.0,
    this.vehicleWakeMinDistanceMeters = 15.0,
    this.largeJumpDistanceMeters = 100.0,
    this.vehicleSpeedThresholdMps = 3.5,
    this.normalSendThrottle = const Duration(seconds: 25),
    this.fastSendThrottle = const Duration(seconds: 15),
    this.lowBatteryNormalSendThrottle = const Duration(seconds: 50),
    this.lowBatteryFastSendThrottle = const Duration(seconds: 30),
    this.initialFailedSendCooldown = const Duration(seconds: 15),
    this.maxFailedSendCooldown = const Duration(minutes: 5),
    this.stationaryInactivityDuration = const Duration(minutes: 4),
    this.deepStationaryInactivityDuration = const Duration(minutes: 20),
    this.heartbeatInterval = const Duration(minutes: 10),
    this.deepStationaryHeartbeatInterval = const Duration(minutes: 15),
    this.lowBatteryHeartbeatInterval = const Duration(minutes: 20),
    this.batteryStateDebounce = const Duration(seconds: 30),
    this.lowBatteryThresholdPercent = 20,
  });

  TrackingPowerMode get currentMode => _currentMode;

  bool get isLowBatteryMode =>
      _batteryLevel != null &&
      _batteryLevel! <= lowBatteryThresholdPercent &&
      _isCharging != true;

  Duration get currentFailureBackoff {
    if (_consecutiveFailures <= 0) return Duration.zero;
    final multiplier = 1 << (_consecutiveFailures - 1).clamp(0, 6);
    final candidate = initialFailedSendCooldown * multiplier;
    return candidate > maxFailedSendCooldown
        ? maxFailedSendCooldown
        : candidate;
  }

  Duration get effectiveHeartbeatInterval {
    if (isLowBatteryMode) return lowBatteryHeartbeatInterval;
    if (_currentMode == TrackingPowerMode.deepStationary) {
      return deepStationaryHeartbeatInterval;
    }
    return heartbeatInterval;
  }

  void setMode(TrackingPowerMode mode) {
    _currentMode = mode;
  }

  /// Updates battery level/charging state and returns true if [isLowBatteryMode]
  /// changed.
  bool updateBatteryState({int? level, bool? isCharging}) {
    final wasLowBattery = isLowBatteryMode;
    if (level != null) {
      _batteryLevel = level;
    }
    if (isCharging != null) {
      _isCharging = isCharging;
    }
    return wasLowBattery != isLowBatteryMode;
  }

  void resetFailureBackoff() {
    _consecutiveFailures = 0;
    _lastFailedSendAt = null;
  }

  /// Evaluates whether [sample] should be transmitted and which [TrackingPowerMode]
  /// the location stream should use.
  LocationDecision evaluatePosition(
    LocationSample sample,
    DateTime now, {
    bool force = false,
  }) {
    final distanceMeters = _lastSentSample == null
        ? null
        : _distance.as(
            LengthUnit.Meter,
            _lastSentSample!.latLng,
            sample.latLng,
          );

    if (force) {
      return LocationDecision(
        shouldSend: true,
        desiredMode: _currentMode,
        isRealMovement: false,
      );
    }

    // Filter out coarse indoor GPS drift unless the displacement clearly exceeds
    // both the error radius and the large-jump threshold (e.g. sudden taxi ride).
    final isCoarseAccuracy =
        sample.accuracy > 0 && sample.accuracy > maxAcceptableAccuracyMeters;
    final significantJumpThreshold =
        sample.accuracy * 1.2 > largeJumpDistanceMeters
        ? sample.accuracy * 1.2
        : largeJumpDistanceMeters;
    final isSignificantJumpBeyondError =
        distanceMeters != null && distanceMeters >= significantJumpThreshold;

    if (isCoarseAccuracy &&
        _lastSentSample != null &&
        !isSignificantJumpBeyondError) {
      return LocationDecision(
        shouldSend: false,
        desiredMode: _currentMode,
        isRealMovement: false,
        skipReason: 'low_accuracy_drift',
      );
    }

    final effectiveMinMovement = isLowBatteryMode
        ? lowBatteryMinMovementDistanceMeters
        : minMovementDistanceMeters;

    final isWakingFromIdle =
        _currentMode != TrackingPowerMode.active && _lastSentSample != null;
    final hasVehicleSpeed =
        sample.speed >= vehicleSpeedThresholdMps &&
        (distanceMeters == null ||
            distanceMeters >= vehicleWakeMinDistanceMeters);

    final bool isRealMovement;
    if (isWakingFromIdle) {
      final wakeDistance = math.max(
        math.max(effectiveMinMovement, stationaryWakeDistanceMeters),
        sample.accuracy * 1.1,
      );
      isRealMovement =
          (distanceMeters != null && distanceMeters >= wakeDistance) ||
          hasVehicleSpeed;
    } else {
      isRealMovement =
          distanceMeters == null ||
          distanceMeters >= effectiveMinMovement ||
          hasVehicleSpeed;
    }

    final TrackingPowerMode desiredMode;
    if (isRealMovement) {
      _lastMovementAt = now;
      desiredMode = TrackingPowerMode.active;
    } else {
      desiredMode = evaluateIdleMode(now);
    }

    final backoff = currentFailureBackoff;
    if (_lastFailedSendAt != null &&
        backoff > Duration.zero &&
        now.difference(_lastFailedSendAt!) < backoff) {
      return LocationDecision(
        shouldSend: false,
        desiredMode: desiredMode,
        isRealMovement: isRealMovement,
        skipReason: 'failure_cooldown',
      );
    }

    if (_lastSuccessfulSendAt != null) {
      final isFastMovement =
          hasVehicleSpeed ||
          (distanceMeters != null && distanceMeters >= largeJumpDistanceMeters);
      final requiredThrottle = isLowBatteryMode
          ? (isFastMovement
                ? lowBatteryFastSendThrottle
                : lowBatteryNormalSendThrottle)
          : (isFastMovement ? fastSendThrottle : normalSendThrottle);
      final elapsed = now.difference(_lastSuccessfulSendAt!);
      if (elapsed < requiredThrottle) {
        final rawRemaining = requiredThrottle - elapsed;
        final remaining = rawRemaining < const Duration(seconds: 1)
            ? const Duration(seconds: 1)
            : rawRemaining;
        return LocationDecision(
          shouldSend: false,
          desiredMode: desiredMode,
          isRealMovement: isRealMovement,
          skipReason: 'throttled',
          trailingFlushDelay: isRealMovement ? remaining : null,
        );
      }
    }

    if (!isRealMovement && _lastSentSample != null) {
      return LocationDecision(
        shouldSend: false,
        desiredMode: desiredMode,
        isRealMovement: false,
        skipReason: 'no_movement',
      );
    }

    return LocationDecision(
      shouldSend: true,
      desiredMode: desiredMode,
      isRealMovement: isRealMovement,
    );
  }

  /// Evaluates the target idle power mode based on how long no real movement
  /// has been observed.
  TrackingPowerMode evaluateIdleMode(DateTime now) {
    if (_lastMovementAt == null) return _currentMode;
    final idle = now.difference(_lastMovementAt!);
    if (idle >= deepStationaryInactivityDuration) {
      return TrackingPowerMode.deepStationary;
    }
    if (idle >= stationaryInactivityDuration) {
      return TrackingPowerMode.stationary;
    }
    return _currentMode;
  }

  /// Returns true when the stream is in [TrackingPowerMode.active] but no real
  /// movement has been observed for [stationaryInactivityDuration].
  bool shouldDowngradeToStationary(DateTime now) {
    return _currentMode == TrackingPowerMode.active &&
        evaluateIdleMode(now) != TrackingPowerMode.active;
  }

  /// Returns true when enough time has elapsed since the last successful send
  /// to warrant a low-power heartbeat check.
  bool shouldSendHeartbeat(DateTime now) {
    final backoff = currentFailureBackoff;
    if (_lastFailedSendAt != null &&
        backoff > Duration.zero &&
        now.difference(_lastFailedSendAt!) < backoff) {
      return false;
    }
    return _lastSuccessfulSendAt == null ||
        now.difference(_lastSuccessfulSendAt!) >= effectiveHeartbeatInterval;
  }

  /// Returns true when charging state actually flipped after initial baseline
  /// and outside [batteryStateDebounce].
  bool shouldSendBatteryStateChange({
    required bool isCharging,
    required DateTime now,
  }) {
    if (_lastReportedCharging == null) {
      _lastReportedCharging = isCharging;
      return false;
    }
    if (_lastReportedCharging == isCharging) {
      return false;
    }
    if (_lastBatteryEventSentAt != null &&
        now.difference(_lastBatteryEventSentAt!) < batteryStateDebounce) {
      return false;
    }
    return true;
  }

  void markSendSucceeded(
    DateTime now, {
    required LocationSample sample,
    int? batteryLevel,
    bool? isCharging,
    bool fromBatteryEvent = false,
  }) {
    _consecutiveFailures = 0;
    _lastFailedSendAt = null;
    _lastSuccessfulSendAt = now;
    _lastSentSample = sample;
    _lastMovementAt ??= now;
    if (batteryLevel != null) {
      _batteryLevel = batteryLevel;
    }
    if (isCharging != null) {
      _isCharging = isCharging;
      _lastReportedCharging = isCharging;
    }
    if (fromBatteryEvent) {
      _lastBatteryEventSentAt = now;
    }
  }

  void markSendFailed(DateTime now) {
    _consecutiveFailures++;
    _lastFailedSendAt = now;
  }
}
