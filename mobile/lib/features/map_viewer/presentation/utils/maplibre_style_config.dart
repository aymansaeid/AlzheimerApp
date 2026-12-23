import 'dart:ui';

/// MapLibre haritası için OpenFreeMap vektör tile stil yapılandırmasıdır.
///
/// Raster (PNG) harita karoları yerine vektör tile stilleri kullanıldığı için
/// zoom ve tema geçişlerinde düşük boyutlu, keskin ve önbelleklenebilir bir
/// harita deneyimi sağlanır.
class MapLibreStyleConfig {
  /// Yalnızca statik sabit ve metot içerdiği için örneklenmesini engeller.
  MapLibreStyleConfig._();

  /// Açık tema için OpenFreeMap `bright` vektör stil URL'si.
  static const String lightStyleUrl =
      'https://tiles.openfreemap.org/styles/bright';

  /// Koyu tema için OpenFreeMap `fiord` vektör stil URL'si.
  static const String darkStyleUrl =
      'https://tiles.openfreemap.org/styles/fiord';

  /// Aktif tema parlaklığına ([brightness]) uygun OpenFreeMap stil URL'sini döndürür.
  static String styleUrlForBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? darkStyleUrl : lightStyleUrl;
  }
}
