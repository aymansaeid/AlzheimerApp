import 'package:latlong2/latlong.dart';
import 'package:maplibre/maplibre.dart';

/// Herhangi bir harita UI paketine bağımlı olmayan eksen hizalı coğrafi
/// sınırlayıcı kutu (bounding box) modelidir.
class MapGeoBounds {
  /// Güney (en küçük enlem) sınırı.
  final double south;

  /// Batı (en küçük boylam) sınırı.
  final double west;

  /// Kuzey (en büyük enlem) sınırı.
  final double north;

  /// Doğu (en büyük boylam) sınırı.
  final double east;

  /// Dört coğrafi kenarla yeni bir sınırlayıcı kutu oluşturur.
  const MapGeoBounds({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  /// Verilen [points] kümesini tamamen kapsayan en küçük [MapGeoBounds]
  /// kutusunu hesaplar; liste boşsa `ArgumentError` fırlatır.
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

  /// Sınırlayıcı kutunun geometrik orta koordinatı.
  LatLng get center => LatLng((south + north) / 2.0, (west + east) / 2.0);

  /// MapLibre kamera API'sinin beklediği `GeoBox` nesnesine dönüştürür.
  GeoBox toGeoBox() => GeoBox(west: west, south: south, east: east, north: north);
}

/// Domain katmanındaki `LatLng` koordinatları ile `package:maplibre` tipleri
/// arasında dönüşüm sağlayan yardımcı adaptördür.
class MapLibreGeoAdapter {
  /// Yalnızca statik dönüşüm metotları sunduğu için örneklenmesini engeller.
  MapLibreGeoAdapter._();

  /// Jeodezik mesafe/ofset hesaplamaları için kullanılan yardımcı nesne.
  static const Distance _distance = Distance();

  /// `latlong2` `LatLng` koordinatını MapLibre `Geographic` tipine çevirir.
  static Geographic toGeographic(LatLng point) {
    return Geographic(lon: point.longitude, lat: point.latitude);
  }

  /// MapLibre `Geographic` koordinatını domain `LatLng` tipine çevirir.
  static LatLng toLatLng(Geographic point) {
    return LatLng(point.lat, point.lon);
  }

  /// Verilen [points] nokta kümesini kapsayan MapLibre `GeoBox` nesnesi üretir.
  static GeoBox toGeoBox(Iterable<LatLng> points) {
    return MapGeoBounds.fromPoints(points).toGeoBox();
  }

  /// [center] merkezli ve [radiusInMeters] yarıçaplı dairesel güvenli bölgeyi
  /// temsil eden, [segments] köşeli kapalı bir jeodezik halka üretir.
  ///
  /// Başlangıç köşesi halkanın kapanması için listenin sonuna tekrar eklenir.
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
    // Poligonun kapanması için ilk noktayı sonuna ekle.
    ring.add(ring.first);
    return ring;
  }

  /// Verilen daire parametrelerinden MapLibre GeoJSON `Polygon` özelliği üretir.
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

  /// Verilen daire parametrelerinden MapLibre GeoJSON `LineString` kenarlık özelliği üretir.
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
