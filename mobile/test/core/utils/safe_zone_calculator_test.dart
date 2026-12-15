import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/utils/safe_zone_calculator.dart';

void main() {
  group('SafeZoneCalculator (512px MapLibre scale)', () {
    test('calculateRadiusInMeters and calculateZoomForRadius round-trip', () {
      const latitude = 41.0082;
      const targetRadiusMeters = 350.0;
      const circleRadiusPx = 120.0;

      final zoom = SafeZoneCalculator.calculateZoomForRadius(
        latitude: latitude,
        radiusInMeters: targetRadiusMeters,
        circleRadiusInPixels: circleRadiusPx,
      );

      final computedRadius = SafeZoneCalculator.calculateRadiusInMeters(
        latitude: latitude,
        zoom: zoom,
        circleRadiusInPixels: circleRadiusPx,
      );

      expect(computedRadius, closeTo(targetRadiusMeters, 0.5));
      expect(zoom, inInclusiveRange(2.0, 19.0));
    });

    test('small safe zones (15m, 30m) round-trip without clamping to 38m', () {
      const latitude = 41.0082;
      const circleRadiusPx = 120.0;

      for (final targetRadius in [15.0, 30.0]) {
        final zoom = SafeZoneCalculator.calculateZoomForRadius(
          latitude: latitude,
          radiusInMeters: targetRadius,
          circleRadiusInPixels: circleRadiusPx,
        );
        final computedRadius = SafeZoneCalculator.calculateRadiusInMeters(
          latitude: latitude,
          zoom: zoom,
          circleRadiusInPixels: circleRadiusPx,
        );
        expect(computedRadius, closeTo(targetRadius, 0.2));
      }
    });

    test('formatRadius formats meters and kilometers', () {
      expect(SafeZoneCalculator.formatRadius(349.6), '350 m');
      expect(SafeZoneCalculator.formatRadius(1460.0), '1.5 km');
    });
  });
}
