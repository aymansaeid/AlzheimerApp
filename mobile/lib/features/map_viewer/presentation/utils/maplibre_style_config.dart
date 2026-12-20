import 'dart:ui';

/// OpenFreeMap vector style configuration for MapLibre.
class MapLibreStyleConfig {
  MapLibreStyleConfig._();

  static const String lightStyleUrl =
      'https://tiles.openfreemap.org/styles/bright';
  static const String darkStyleUrl =
      'https://tiles.openfreemap.org/styles/fiord';

  static String styleUrlForBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? darkStyleUrl : lightStyleUrl;
  }
}
