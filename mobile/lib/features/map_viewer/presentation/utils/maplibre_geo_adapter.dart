import 'package:latlong2/latlong.dart';
import 'package:maplibre/maplibre.dart';

/// Axis-aligned geographic bounding box independent of any map UI package.
class MapGeoBounds {
  final double south;
  final double west;
  final double north;
  final double east;

  const MapGeoBounds({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  factory MapGeoBounds.fromPoints(Iterable<LatLng> points) {
    final iterator = points.iterator;
    if (!iterator.moveNext()) {
      throw ArgumentError.value(points, 'points', 'must not be empty');
    }

    var south = iterator.current.latitude;
    var north = south;
    var west = iterator.current.longitude;
    var east = west;

    while (iterator.moveNext()) {
      final p = iterator.current;
      if (p.latitude < south) south = p.latitude;
      if (p.latitude > north) north = p.latitude;
      if (p.longitude < west) west = p.longitude;
      if (p.longitude > east) east = p.longitude;
    }

    return MapGeoBounds(south: south, west: west, north: north, east: east);
  }

  LatLng get center => LatLng((south + north) / 2.0, (west + east) / 2.0);

  GeoBox toGeoBox() => GeoBox(west: west, south: south, east: east, north: north);
}

/// Adapters between domain [LatLng] coordinates and `package:maplibre` types.
class MapLibreGeoAdapter {
  MapLibreGeoAdapter._();

  static const Distance _distance = Distance();

  static Geographic toGeographic(LatLng point) {
    return Geographic(lon: point.longitude, lat: point.latitude);
  }

  static LatLng toLatLng(Geographic point) {
    return LatLng(point.lat, point.lon);
  }

  static GeoBox toGeoBox(Iterable<LatLng> points) {
    return MapGeoBounds.fromPoints(points).toGeoBox();
  }

  /// Generates a closed geodesic ring of [segments] vertices for rendering
  /// circular safe zones on MapLibre [PolygonLayer] / [PolylineLayer].
  static List<Geographic> buildCircleRing(
    LatLng center,
    double radiusInMeters, {
    int segments = 64,
  }) {
    if (segments < 3) {
      throw ArgumentError.value(segments, 'segments', 'must be >= 3');
    }
    if (radiusInMeters <= 0) {
      final pt = toGeographic(center);
      return List<Geographic>.filled(segments + 1, pt, growable: false);
    }

    final ring = <Geographic>[];
    for (var i = 0; i < segments; i++) {
      final bearing = (i * 360.0) / segments;
      final vertex = _distance.offset(center, radiusInMeters, bearing);
      ring.add(toGeographic(vertex));
    }
    ring.add(ring.first);
    return ring;
  }

  static Feature<Polygon> buildCirclePolygonFeature(
    LatLng center,
    double radiusInMeters, {
    int segments = 64,
  }) {
    final ring = buildCircleRing(center, radiusInMeters, segments: segments);
    return Feature(
      geometry: Polygon([PositionSeries.from(ring)]),
    );
  }

  static Feature<LineString> buildCircleOutlineFeature(
    LatLng center,
    double radiusInMeters, {
    int segments = 64,
  }) {
    final ring = buildCircleRing(center, radiusInMeters, segments: segments);
    return Feature(
      geometry: LineString(PositionSeries.from(ring)),
    );
  }
}
