import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/features/map_viewer/presentation/utils/maplibre_geo_adapter.dart';

void main() {
  group('MapLibreGeoAdapter', () {
    test('preserves lon/lat order between LatLng and Geographic', () {
      const point = LatLng(41.0082, 28.9784);
      final geo = MapLibreGeoAdapter.toGeographic(point);

      expect(geo.lat, closeTo(41.0082, 1e-6));
      expect(geo.lon, closeTo(28.9784, 1e-6));

      final roundTrip = MapLibreGeoAdapter.toLatLng(geo);
      expect(roundTrip.latitude, closeTo(point.latitude, 1e-6));
      expect(roundTrip.longitude, closeTo(point.longitude, 1e-6));
    });

    test('builds closed 64-segment geodesic circle ring with accurate radius', () {
      const center = LatLng(41.0082, 28.9784);
      const radiusMeters = 500.0;

      final ring = MapLibreGeoAdapter.buildCircleRing(
        center,
        radiusMeters,
        segments: 64,
      );

      expect(ring, hasLength(65));
      expect(ring.first, ring.last);

      const distance = Distance();
      for (final vertex in ring) {
        final d = distance.as(
          LengthUnit.Meter,
          center,
          MapLibreGeoAdapter.toLatLng(vertex),
        );
        expect(d, closeTo(radiusMeters, 1.5));
      }
    });

    test('computes GeoBox bounds and center accurately', () {
      final bounds = MapGeoBounds.fromPoints(const [
        LatLng(40.0, 28.0),
        LatLng(42.0, 30.0),
      ]);

      expect(bounds.south, 40.0);
      expect(bounds.north, 42.0);
      expect(bounds.west, 28.0);
      expect(bounds.east, 30.0);
      expect(bounds.center.latitude, 41.0);
      expect(bounds.center.longitude, 29.0);
    });
  });
}
