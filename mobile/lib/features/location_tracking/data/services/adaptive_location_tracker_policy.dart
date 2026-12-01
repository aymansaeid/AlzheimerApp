import 'package:latlong2/latlong.dart';

/// Power/accuracy profile for background location streaming.
enum TrackingPowerMode { stationary, active }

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

  const LocationDecision({
    required this.shouldSend,
    required this.desiredMode,
    required this.isRealMovement,
    this.skipReason,
  });
}

/// Encapsulates battery-aware movement detection (both walking and vehicle/taxi),
/// indoor GPS drift filtering, failure-safe throttling, and heartbeat cadence.
class AdaptiveLocationTrackerPolicy {
  final double maxAcceptableAccuracyMeters;
  final double minMovementDistanceMeters;
  final double largeJumpDistanceMeters;
  final double vehicleSpeedThresholdMps;
  final Duration normalSendThrottle;
  final Duration fastSendThrottle;
  final Duration failedSendCooldown;
  final Duration stationaryInactivityDuration;
  final Duration heartbeatInterval;
  final Duration batteryStateDebounce;

  static const Distance _distance = Distance();

  TrackingPowerMode _currentMode = TrackingPowerMode.active;
  DateTime? _lastSuccessfulSendAt;
  DateTime? _lastFailedSendAt;
  DateTime? _lastMovementAt;
  LocationSample? _lastSentSample;
  bool? _lastReportedCharging;
  DateTime? _lastBatteryEventSentAt;

  AdaptiveLocationTrackerPolicy({
    this.maxAcceptableAccuracyMeters = 80.0,
    this.minMovementDistanceMeters = 25.0,
    this.largeJumpDistanceMeters = 100.0,
    this.vehicleSpeedThresholdMps = 3.5,
    this.normalSendThrottle = const Duration(seconds: 25),
    this.fastSendThrottle = const Duration(seconds: 15),
    this.failedSendCooldown = const Duration(seconds: 5),
    this.stationaryInactivityDuration = const Duration(minutes: 4),
    this.heartbeatInterval = const Duration(minutes: 10),
    this.batteryStateDebounce = const Duration(seconds: 30),
  });

  TrackingPowerMode get currentMode => _currentMode;

  void setMode(TrackingPowerMode mode) {
    _currentMode = mode;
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

    final isRealMovement =
        distanceMeters == null ||
        distanceMeters >= minMovementDistanceMeters ||
        sample.speed >= vehicleSpeedThresholdMps;

    TrackingPowerMode desiredMode;
    if (isRealMovement) {
      _lastMovementAt = now;
      desiredMode = TrackingPowerMode.active;
    } else if (_lastMovementAt != null &&
        now.difference(_lastMovementAt!) >= stationaryInactivityDuration) {
      desiredMode = TrackingPowerMode.stationary;
    } else {
      desiredMode = _currentMode;
    }

    if (_lastFailedSendAt != null &&
        now.difference(_lastFailedSendAt!) < failedSendCooldown) {
      return LocationDecision(
        shouldSend: false,
        desiredMode: desiredMode,
        isRealMovement: isRealMovement,
        skipReason: 'failure_cooldown',
      );
    }

    if (_lastSuccessfulSendAt != null) {
      final isFastMovement =
          sample.speed >= vehicleSpeedThresholdMps ||
          (distanceMeters != null &&
              distanceMeters >= largeJumpDistanceMeters);
      final requiredThrottle =
          isFastMovement ? fastSendThrottle : normalSendThrottle;
      if (now.difference(_lastSuccessfulSendAt!) < requiredThrottle) {
        return LocationDecision(
          shouldSend: false,
          desiredMode: desiredMode,
          isRealMovement: isRealMovement,
          skipReason: 'throttled',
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

  /// Returns true when the stream is in [TrackingPowerMode.active] but no real
  /// movement has been observed for [stationaryInactivityDuration].
  bool shouldDowngradeToStationary(DateTime now) {
    return _currentMode == TrackingPowerMode.active &&
        _lastMovementAt != null &&
        now.difference(_lastMovementAt!) >= stationaryInactivityDuration;
  }

  /// Returns true when enough time has elapsed since the last successful send
  /// to warrant a low-power heartbeat check.
  bool shouldSendHeartbeat(DateTime now) {
    if (_lastFailedSendAt != null &&
        now.difference(_lastFailedSendAt!) < failedSendCooldown) {
      return false;
    }
    return _lastSuccessfulSendAt == null ||
        now.difference(_lastSuccessfulSendAt!) >= heartbeatInterval;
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
    bool? isCharging,
    bool fromBatteryEvent = false,
  }) {
    _lastSuccessfulSendAt = now;
    _lastFailedSendAt = null;
    _lastSentSample = sample;
    _lastMovementAt ??= now;
    if (isCharging != null) {
      _lastReportedCharging = isCharging;
    }
    if (fromBatteryEvent) {
      _lastBatteryEventSentAt = now;
    }
  }

  void markSendFailed(DateTime now) {
    _lastFailedSendAt = now;
  }
}
