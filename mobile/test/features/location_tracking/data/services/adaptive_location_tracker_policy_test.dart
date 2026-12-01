import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/location_tracking/data/services/adaptive_location_tracker_policy.dart';

void main() {
  late AdaptiveLocationTrackerPolicy policy;
  final t0 = DateTime(2026, 12, 1, 10, 0, 0);

  const homeSample = LocationSample(
    latitude: 41.0082,
    longitude: 28.9784,
    accuracy: 15,
    speed: 0,
  );

  setUp(() {
    policy = AdaptiveLocationTrackerPolicy();
  });

  test('initial fix is accepted and sent', () {
    final decision = policy.evaluatePosition(homeSample, t0);

    expect(decision.shouldSend, isTrue);
    expect(decision.desiredMode, TrackingPowerMode.active);
    expect(decision.isRealMovement, isTrue);
  });

  test('indoor GPS drift with coarse accuracy is skipped', () {
    policy.evaluatePosition(homeSample, t0);
    policy.markSendSucceeded(t0, sample: homeSample);

    // ~45m drift with 150m accuracy -> clearly indoor noise, < 150 * 1.2 = 180m
    const driftSample = LocationSample(
      latitude: 41.0086,
      longitude: 28.9784,
      accuracy: 150,
      speed: 0,
    );

    final decision = policy.evaluatePosition(
      driftSample,
      t0.add(const Duration(seconds: 40)),
    );

    expect(decision.shouldSend, isFalse);
    expect(decision.skipReason, 'low_accuracy_drift');
    expect(decision.isRealMovement, isFalse);
  });

  test(
    'sudden taxi jump from stationary mode even with coarse accuracy upgrades to active and sends immediately',
    () {
      policy.evaluatePosition(homeSample, t0);
      policy.markSendSucceeded(t0, sample: homeSample);
      policy.setMode(TrackingPowerMode.stationary);

      // ~250m jump with 95m accuracy (> 95 * 1.2 = 114m)
      const taxiJumpSample = LocationSample(
        latitude: 41.01045,
        longitude: 28.9784,
        accuracy: 95,
        speed: 8.5,
      );

      final decision = policy.evaluatePosition(
        taxiJumpSample,
        t0.add(const Duration(seconds: 30)),
      );

      expect(decision.shouldSend, isTrue);
      expect(decision.desiredMode, TrackingPowerMode.active);
      expect(decision.isRealMovement, isTrue);
    },
  );

  test(
    'walking movement wakes stationary mode to active and respects 25s normal throttle',
    () {
      policy.evaluatePosition(homeSample, t0);
      policy.markSendSucceeded(t0, sample: homeSample);
      policy.setMode(TrackingPowerMode.stationary);

      // ~33m walk at walking speed
      const walk1 = LocationSample(
        latitude: 41.0085,
        longitude: 28.9784,
        accuracy: 12,
        speed: 1.2,
      );

      // Too soon (10s < 25s) -> throttled, but desiredMode upgrades to active
      final tooSoon = policy.evaluatePosition(
        walk1,
        t0.add(const Duration(seconds: 10)),
      );
      expect(tooSoon.shouldSend, isFalse);
      expect(tooSoon.skipReason, 'throttled');
      expect(tooSoon.desiredMode, TrackingPowerMode.active);

      // After 25s -> allowed
      final allowed = policy.evaluatePosition(
        walk1,
        t0.add(const Duration(seconds: 26)),
      );
      expect(allowed.shouldSend, isTrue);
      expect(allowed.desiredMode, TrackingPowerMode.active);
    },
  );

  test('high-speed vehicle movement uses 15s fast throttle instead of 25s', () {
    policy.evaluatePosition(homeSample, t0);
    policy.markSendSucceeded(t0, sample: homeSample);

    const fastSample = LocationSample(
      latitude: 41.0092,
      longitude: 28.9784,
      accuracy: 12,
      speed: 10.0,
    );

    final at12s = policy.evaluatePosition(
      fastSample,
      t0.add(const Duration(seconds: 12)),
    );
    expect(at12s.shouldSend, isFalse);
    expect(at12s.skipReason, 'throttled');

    final at16s = policy.evaluatePosition(
      fastSample,
      t0.add(const Duration(seconds: 16)),
    );
    expect(at16s.shouldSend, isTrue);
  });

  test('active mode downgrades to stationary after 4 minutes without movement', () {
    policy.evaluatePosition(homeSample, t0);
    policy.markSendSucceeded(t0, sample: homeSample);

    expect(
      policy.shouldDowngradeToStationary(t0.add(const Duration(minutes: 3))),
      isFalse,
    );
    expect(
      policy.shouldDowngradeToStationary(t0.add(const Duration(minutes: 4))),
      isTrue,
    );
  });

  test(
    'failed send does not advance lastSuccessfulSendAt and allows retry after 5s cooldown',
    () {
      policy.evaluatePosition(homeSample, t0);
      policy.markSendFailed(t0);

      // Within 5s cooldown -> blocked
      final duringCooldown = policy.evaluatePosition(
        homeSample,
        t0.add(const Duration(seconds: 3)),
      );
      expect(duringCooldown.shouldSend, isFalse);
      expect(duringCooldown.skipReason, 'failure_cooldown');

      // After 5s cooldown -> retries immediately without waiting 25s
      final afterCooldown = policy.evaluatePosition(
        homeSample,
        t0.add(const Duration(seconds: 6)),
      );
      expect(afterCooldown.shouldSend, isTrue);
    },
  );

  test('heartbeat is skipped within 10 minutes and fires at/after 10 minutes', () {
    policy.evaluatePosition(homeSample, t0);
    policy.markSendSucceeded(t0, sample: homeSample);

    expect(
      policy.shouldSendHeartbeat(t0.add(const Duration(minutes: 9))),
      isFalse,
    );
    expect(
      policy.shouldSendHeartbeat(t0.add(const Duration(minutes: 10))),
      isTrue,
    );
  });

  test(
    'battery charging state change triggers only on real flip and respects 30s debounce',
    () {
      // First call establishes baseline without firing
      expect(
        policy.shouldSendBatteryStateChange(isCharging: false, now: t0),
        isFalse,
      );
      // Same state -> false
      expect(
        policy.shouldSendBatteryStateChange(
          isCharging: false,
          now: t0.add(const Duration(seconds: 5)),
        ),
        isFalse,
      );
      // Real flip -> true
      final tFlip = t0.add(const Duration(seconds: 10));
      expect(
        policy.shouldSendBatteryStateChange(isCharging: true, now: tFlip),
        isTrue,
      );
      policy.markSendSucceeded(
        tFlip,
        sample: homeSample,
        isCharging: true,
        fromBatteryEvent: true,
      );

      // Flip back within 30s -> debounced
      expect(
        policy.shouldSendBatteryStateChange(
          isCharging: false,
          now: tFlip.add(const Duration(seconds: 15)),
        ),
        isFalse,
      );
      // Flip back after 30s -> allowed
      expect(
        policy.shouldSendBatteryStateChange(
          isCharging: false,
          now: tFlip.add(const Duration(seconds: 31)),
        ),
        isTrue,
      );
    },
  );
}
