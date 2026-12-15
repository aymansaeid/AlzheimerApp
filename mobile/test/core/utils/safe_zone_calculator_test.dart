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
      expect(zoom, inInclusiveRange(2.0, 17.5));
    });

    test('formatRadius formats meters and kilometers', () {
      expect(SafeZoneCalculator.formatRadius(349.6), '350 m');
      expect(SafeZoneCalculator.formatRadius(1460.0), '1.5 km');
    });
  });
}
