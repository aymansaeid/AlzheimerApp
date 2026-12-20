import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/location_tracking/data/services/adaptive_location_tracker_policy.dart';

void main() {
  const baseLat = 41.0082;
  const baseLng = 28.9784;

  // ~11.1m per 0.0001 deg latitude
  LocationSample sampleAt({
    double dLat = 0.0,
    double accuracy = 10.0,
    double speed = 0.0,
  }) {
    return LocationSample(
      latitude: baseLat + dLat,
      longitude: baseLng,
      accuracy: accuracy,
      speed: speed,
    );
  }

  group('AdaptiveLocationTrackerPolicy', () {
    test('initial position sends immediately and sets baseline', () {
      final policy = AdaptiveLocationTrackerPolicy();
      final t0 = DateTime(2026, 12, 20, 12, 0, 0);
      final s0 = sampleAt();

      final decision = policy.evaluatePosition(s0, t0);
      expect(decision.shouldSend, isTrue);
      expect(decision.desiredMode, TrackingPowerMode.active);
      expect(decision.isRealMovement, isTrue);
      expect(decision.trailingFlushDelay, isNull);
    });

    test('rejects coarse indoor GPS drift when displacement is small', () {
      final policy = AdaptiveLocationTrackerPolicy();
      final t0 = DateTime(2026, 12, 20, 12, 0, 0);
      final s0 = sampleAt();
      policy.markSendSucceeded(t0, sample: s0);

      // ~33m displacement with 120m coarse accuracy -> drift
      final decision = policy.evaluatePosition(
        sampleAt(dLat: 0.0003, accuracy: 120.0),
        t0.add(const Duration(seconds: 30)),
      );

      expect(decision.shouldSend, isFalse);
      expect(decision.skipReason, 'low_accuracy_drift');
      expect(decision.trailingFlushDelay, isNull);
    });

    test('accepts coarse accuracy when jump exceeds error-adjusted threshold', () {
      final policy = AdaptiveLocationTrackerPolicy();
      final t0 = DateTime(2026, 12, 20, 12, 0, 0);
      final s0 = sampleAt();
      policy.markSendSucceeded(t0, sample: s0);

      // accuracy 100m -> threshold 120m; 0.0015 deg ≈ 167m
      final decision = policy.evaluatePosition(
        sampleAt(dLat: 0.0015, accuracy: 100.0),
        t0.add(const Duration(seconds: 30)),
      );

      expect(decision.shouldSend, isTrue);
      expect(decision.isRealMovement, isTrue);
    });

    test('applies normal (25s) vs fast/vehicle (15s) throttle and trailing flush', () {
      final policy = AdaptiveLocationTrackerPolicy();
      final t0 = DateTime(2026, 12, 20, 12, 0, 0);
      final s0 = sampleAt();
      policy.markSendSucceeded(t0, sample: s0);

      // Walking ~33m after 10s -> throttled with 15s trailing flush delay
      final throttledWalk = policy.evaluatePosition(
        sampleAt(dLat: 0.0003, speed: 1.2),
        t0.add(const Duration(seconds: 10)),
      );
      expect(throttledWalk.shouldSend, isFalse);
      expect(throttledWalk.skipReason, 'throttled');
      expect(throttledWalk.trailingFlushDelay, const Duration(seconds: 15));

      // Vehicle (>= 3.5 m/s) after 16s -> passes fastSendThrottle (15s)
      final fastMove = policy.evaluatePosition(
        sampleAt(dLat: 0.0006, speed: 5.0),
        t0.add(const Duration(seconds: 16)),
      );
      expect(fastMove.shouldSend, isTrue);
      expect(fastMove.isRealMovement, isTrue);

      // Non-movement during throttle has null trailingFlushDelay
      final nonMovement = policy.evaluatePosition(
        sampleAt(dLat: 0.00005),
        t0.add(const Duration(seconds: 5)),
      );
      expect(nonMovement.shouldSend, isFalse);
      expect(nonMovement.trailingFlushDelay, isNull);
    });

    test('transitions active -> stationary (4m) -> deepStationary (20m)', () {
      final policy = AdaptiveLocationTrackerPolicy();
      final t0 = DateTime(2026, 12, 20, 12, 0, 0);
      policy.markSendSucceeded(t0, sample: sampleAt());

      expect(policy.evaluateIdleMode(t0.add(const Duration(minutes: 3))),
          TrackingPowerMode.active);

      final stationaryMode =
          policy.evaluateIdleMode(t0.add(const Duration(minutes: 4)));
      expect(stationaryMode, TrackingPowerMode.stationary);
      expect(policy.shouldDowngradeToStationary(
          t0.add(const Duration(minutes: 4))), isTrue);

      policy.setMode(TrackingPowerMode.stationary);
      expect(policy.effectiveHeartbeatInterval, const Duration(minutes: 10));

      final deepMode =
          policy.evaluateIdleMode(t0.add(const Duration(minutes: 20)));
      expect(deepMode, TrackingPowerMode.deepStationary);

      policy.setMode(TrackingPowerMode.deepStationary);
      expect(policy.effectiveHeartbeatInterval, const Duration(minutes: 15));
    });

    test('stationary mode applies wake hysteresis against small indoor jitter', () {
      final policy = AdaptiveLocationTrackerPolicy();
      final t0 = DateTime(2026, 12, 20, 12, 0, 0);
      policy.markSendSucceeded(t0, sample: sampleAt());
      policy.setMode(TrackingPowerMode.stationary);

      // ~28m jitter (0.00025 deg) is below 40m stationaryWakeDistanceMeters
      final jitterDecision = policy.evaluatePosition(
        sampleAt(dLat: 0.00025, accuracy: 15.0),
        t0.add(const Duration(minutes: 5)),
      );
      expect(jitterDecision.shouldSend, isFalse);
      expect(jitterDecision.isRealMovement, isFalse);
      expect(jitterDecision.desiredMode, TrackingPowerMode.stationary);

      // ~55m real movement (0.0005 deg) wakes active mode
      final realMoveDecision = policy.evaluatePosition(
        sampleAt(dLat: 0.0005, accuracy: 15.0),
        t0.add(const Duration(minutes: 5, seconds: 10)),
      );
      expect(realMoveDecision.shouldSend, isTrue);
      expect(realMoveDecision.isRealMovement, isTrue);
      expect(realMoveDecision.desiredMode, TrackingPowerMode.active);
    });

    test('exponential failure backoff caps at 5 minutes and resets on success/reconnect', () {
      final policy = AdaptiveLocationTrackerPolicy();
      final t0 = DateTime(2026, 12, 20, 12, 0, 0);
      policy.markSendSucceeded(t0, sample: sampleAt());

      expect(policy.currentFailureBackoff, Duration.zero);

      policy.markSendFailed(t0.add(const Duration(seconds: 10)));
      expect(policy.currentFailureBackoff, const Duration(seconds: 15));
      expect(policy.shouldSendHeartbeat(t0.add(const Duration(seconds: 20))),
          isFalse);

      policy.markSendFailed(t0.add(const Duration(seconds: 30)));
      expect(policy.currentFailureBackoff, const Duration(seconds: 30));

      policy.markSendFailed(t0.add(const Duration(minutes: 1)));
      expect(policy.currentFailureBackoff, const Duration(seconds: 60));

      policy.markSendFailed(t0.add(const Duration(minutes: 2)));
      expect(policy.currentFailureBackoff, const Duration(seconds: 120));

      policy.markSendFailed(t0.add(const Duration(minutes: 4)));
      expect(policy.currentFailureBackoff, const Duration(seconds: 240));

      policy.markSendFailed(t0.add(const Duration(minutes: 8)));
      expect(policy.currentFailureBackoff, const Duration(minutes: 5));

      policy.resetFailureBackoff();
      expect(policy.currentFailureBackoff, Duration.zero);
    });

    test('low-battery survival mode activates <= 20% when not charging and deactivates on charge', () {
      final policy = AdaptiveLocationTrackerPolicy();
      final t0 = DateTime(2026, 12, 20, 12, 0, 0);
      policy.markSendSucceeded(
        t0,
        sample: sampleAt(),
        batteryLevel: 20,
        isCharging: false,
      );

      expect(policy.isLowBatteryMode, isTrue);
      expect(policy.effectiveHeartbeatInterval, const Duration(minutes: 20));

      // ~33m movement is below 40m low-battery minMovementDistanceMeters
      final smallMove = policy.evaluatePosition(
        sampleAt(dLat: 0.0003),
        t0.add(const Duration(minutes: 1)),
      );
      expect(smallMove.shouldSend, isFalse);
      expect(smallMove.skipReason, 'no_movement');

      // ~55m movement after 30s is still throttled by 50s lowBatteryNormalSendThrottle
      final throttledLowBat = policy.evaluatePosition(
        sampleAt(dLat: 0.0005),
        t0.add(const Duration(seconds: 30)),
      );
      expect(throttledLowBat.shouldSend, isFalse);
      expect(throttledLowBat.skipReason, 'throttled');
      expect(throttledLowBat.trailingFlushDelay, const Duration(seconds: 20));

      // Plugging charger disables low-battery mode immediately
      final changed = policy.updateBatteryState(isCharging: true);
      expect(changed, isTrue);
      expect(policy.isLowBatteryMode, isFalse);
      expect(policy.effectiveHeartbeatInterval, const Duration(minutes: 10));
    });

    test('battery state change suppresses baseline and respects 30s debounce', () {
      final policy = AdaptiveLocationTrackerPolicy();
      final t0 = DateTime(2026, 12, 20, 12, 0, 0);

      // First call sets baseline -> false
      expect(
        policy.shouldSendBatteryStateChange(isCharging: false, now: t0),
        isFalse,
      );
      // Same state -> false
      expect(
        policy.shouldSendBatteryStateChange(
          isCharging: false,
          now: t0.add(const Duration(seconds: 10)),
        ),
        isFalse,
      );
      // Flipped -> true
      final tFlip = t0.add(const Duration(seconds: 15));
      expect(
        policy.shouldSendBatteryStateChange(isCharging: true, now: tFlip),
        isTrue,
      );
      policy.markSendSucceeded(
        tFlip,
        sample: sampleAt(),
        isCharging: true,
        fromBatteryEvent: true,
      );

      // Flipped again within 30s debounce -> false
      expect(
        policy.shouldSendBatteryStateChange(
          isCharging: false,
          now: tFlip.add(const Duration(seconds: 10)),
        ),
        isFalse,
      );
      // Flipped outside 30s debounce -> true
      expect(
        policy.shouldSendBatteryStateChange(
          isCharging: false,
          now: tFlip.add(const Duration(seconds: 31)),
        ),
        isTrue,
      );
    });
  });
}
