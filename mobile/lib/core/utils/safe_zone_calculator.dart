import 'dart:math' as math;

/// MapLibre'nin 512px vektör tile Web Mercator projeksiyonunda sabit ekran
/// piksel yarıçapı, gerçek dünya metre yarıçapı ve zoom seviyesi arasında
/// dönüşüm yapan yardımcı sınıftır.
class SafeZoneCalculator {
  /// Ekranda sabit piksel yarıçapına sahip bir çemberin, verilen [latitude]
  /// ve [zoom] seviyesinde gerçek dünyada kaç metre yarıçapa denk geldiğini
  /// hesaplar.
  ///
  /// [circleRadiusInPixels] ekranda çizilen sabit çemberin piksel yarıçapıdır
  /// (ör. 240 px çap için 120 px).
  static double calculateRadiusInMeters({
    required double latitude,
    required double zoom,
    required double circleRadiusInPixels,
  }) {
    // Ekvatorda zoom 0 seviyesinde 512px vektör tile başına düşen metre/piksel sabiti.
    const double earthCircumferencePerTile = 78271.51696;

    // Mercator projeksiyonunda kutuplara gidildikçe piksel başına metre cos(lat) ile küçülür.
    final double latRadians = latitude * (math.pi / 180.0);
    final double metersPerPixel =
        (earthCircumferencePerTile * math.cos(latRadians)) /
        math.pow(2.0, zoom);

    return metersPerPixel * circleRadiusInPixels;
  }

  /// Verilen [radiusInMeters] gerçek dünya yarıçapının ekranda
  /// [circleRadiusInPixels] sabit çemberine oturacağı harita zoom seviyesini
  /// hesaplar ve `2.0..19.0` aralığında sınırlandırır.
  static double calculateZoomForRadius({
    required double latitude,
    required double radiusInMeters,
    required double circleRadiusInPixels,
  }) {
    if (radiusInMeters <= 0 || circleRadiusInPixels <= 0) {
      return 14.0;
    }

    const double earthCircumferencePerTile = 78271.51696;
    final double latRadians = latitude * (math.pi / 180.0);
    final double cosLat = math.cos(latRadians).abs().clamp(0.01, 1.0);
    final double ratio =
        (earthCircumferencePerTile * cosLat * circleRadiusInPixels) /
        radiusInMeters;
    if (ratio <= 0) return 14.0;

    // Ters Mercator dönüşümü: zoom = log2(ratio).
    final double zoom = math.log(ratio) / math.ln2;
    return zoom.clamp(2.0, 19.0);
  }

  /// [radiusInMeters] değerini kullanıcı arayüzünde okunaklı biçimde
  /// formatlar (ör. `'350 m'` veya `'1.4 km'`).
  static String formatRadius(double radiusInMeters) {
    if (radiusInMeters >= 1000) {
      final km = radiusInMeters / 1000.0;
      return '${km.toStringAsFixed(1)} km';
    }
    return '${radiusInMeters.round()} m';
  }
}
