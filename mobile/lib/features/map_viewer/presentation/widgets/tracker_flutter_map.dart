import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/patient_entity.dart';
import '../bloc/tracker_map_state.dart';
import '../utils/initial_map_camera_resolver.dart';
import '../utils/maplibre_geo_adapter.dart';
import '../utils/maplibre_style_config.dart';
import '../utils/patient_marker_z_order.dart';
import 'expandable_patient_marker.dart';
import 'follower_location_marker.dart';

/// Takipçi haritasını render eden ana harita bileşenidir.
///
/// Sınıf ve dosya adı geçmişten `TrackerFlutterMap` olarak kalmış olsa da,
/// mevcut mimari `flutter_map` **kullanmaz**; bunun yerine **`MapLibreMap`**
/// (`package:maplibre`) ve **OpenFreeMap vektör tile'ları** üzerine kuruludur.
///
/// `flutter_map`'te ani kaydırma veya uzun konum atlamalarında görülen gri/boş
/// karelerin burada oluşmamasının temel sebepleri şunlardır:
/// - **Native GPU Vektör Render:** Raster PNG karolar yerine vektör tile'lar
///   OpenGL/Metal üzerinde doğrudan GPU ile çizilir.
/// - **Yerel Disk/Bellek Tile Önbelleği ve Overzooming:** İndirilen vektör
///   tile'lar MapLibre Native tarafından otomatik önbelleklenir; yeni zoom
///   seviyesi indirilene kadar mevcut üst/alt tile ölçeklenerek boş kare
///   oluşması engellenir.
/// - **Yalıtılmış Overlay Katmanları:** Güvenli bölge çemberleri ekran dışı
///   eleme (culling) yapan `CustomPaint` + `RepaintBoundary` katmanında, hasta
///   işaretçileri ise kendi `RepaintBoundary` sınırlarında çizilir.
class TrackerFlutterMap extends StatelessWidget {
  /// Haritanın ilk çiziminde kullanılacak kilitli kamera hedefi.
  final InitialMapCameraTarget initialTarget;

  /// Takip edilen hastaları, takipçi konumunu ve düzenleme modunu tutan durum.
  final TrackerMapState state;

  /// Üst uyarı banner'larının yüksekliğine göre dinamik üst kamera boşluğu.
  final double topPadding;

  /// Seçili hasta için vurgulanan güvenli bölgenin kimliği.
  final String? focusedSafeZoneId;

  /// Marker ölçeklendirmesini tüm haritayı rebuild etmeden güncelleyen zoom dinleyicisi.
  final ValueListenable<double> mapZoomNotifier;

  /// Native `MapController` hazır olduğunda üst katmana bildiren geri çağırım.
  final ValueChanged<MapController> onMapCreated;

  /// Her kamera hareketinde merkez, zoom, yön ve jest bilgisini ileten geri çağırım.
  final void Function(
    LatLng center,
    double zoom,
    double bearing,
    bool hasGesture,
  )
  onPositionChanged;

  /// Haritanın boş bir alanına dokunulduğunda tetiklenen geri çağırım.
  final VoidCallback onTapEmptyMap;

  /// Bir hasta işaretçisine dokunulduğunda tetiklenen geri çağırım.
  final ValueChanged<PatientEntity> onPatientMarkerTap;

  /// Harita bileşenini gerekli durum ve geri çağırımlarla oluşturur.
  const TrackerFlutterMap({
    super.key,
    required this.initialTarget,
    required this.state,
    required this.topPadding,
    required this.focusedSafeZoneId,
    required this.mapZoomNotifier,
    required this.onMapCreated,
    required this.onPositionChanged,
    required this.onTapEmptyMap,
    required this.onPatientMarkerTap,
  });

  /// Açık/koyu temaya uygun OpenFreeMap vektör stiliyle `MapLibreMap` ağacını oluşturur.
  @override
  Widget build(BuildContext context) {
    final selectedPatient = state.selectedPatient;
    // Tema parlaklığına göre bright (açık) veya fiord (koyu) vektör stilini seç.
    final styleUrl = MapLibreStyleConfig.styleUrlForBrightness(
      Theme.of(context).brightness,
    );

    // Başlangıç kamerasını bounds (çoklu nokta/alan) veya tek merkez konumuna göre kur.
    final initCamera = initialTarget.bounds != null
        ? CameraUpdate.bounds(
            initialTarget.bounds!.toGeoBox(),
            padding: EdgeInsets.fromLTRB(
              36,
              topPadding,
              36,
              selectedPatient != null ? 236 : 96,
            ),
            maxZoom: 15.5,
            pitch: 0.0,
          )
        : CameraUpdate.position(
            center: MapLibreGeoAdapter.toGeographic(initialTarget.center),
            zoom: initialTarget.zoom,
            pitch: 0.0,
          );

    return MapLibreMap(
      options: MapOptions(
        style: MapStyle.url(styleUrl),
        initCamera: initCamera,
        minZoom: 2.0,
        maxZoom: 19.0,
        minPitch: 0.0,
        maxPitch: 0.0,
        // Haritanın kutup ve sınır dışına kaymasını engelle.
        maxBounds: const GeoBox(
          west: -180.0,
          south: -85.0,
          east: 180.0,
          north: 85.0,
        ),
        movements: const MapMovements(
          pan: true,
          zoom: true,
          rotate: true,
          pitch: false,
        ),
        gestures: const MapGestures(twoFingerDrag: false),
      ),
      onMapCreated: onMapCreated,
      onCameraMove: (event) => onPositionChanged(
        MapLibreGeoAdapter.toLatLng(event.camera.center),
        event.camera.zoom,
        event.camera.bearing,
        event.reason == CameraChangeReason.gesture,
      ),
      onClick: (_) => onTapEmptyMap(),
      children: [
        _SafeZoneCanvasLayer(
          specs: _collectSafeZoneSpecs(context),
        ),
        _buildMarkerLayer(),
      ],
    );
  }

  /// Görünür olması gereken güvenli bölgeleri renk, dolgu saydamlığı ve
  /// çizgi kalınlığıyla birlikte [_SafeZoneCircleSpec] listesine toplar.
  ///
  /// Yalnızca seçili hastanın veya güvenli bölge dışındaki hastaların bölgeleri
  /// çizilir; aktif olarak düzenlenen bölge çift çizilmemesi için atlanır.
  List<_SafeZoneCircleSpec> _collectSafeZoneSpecs(BuildContext context) {
    final appColors = Theme.of(context).appColors;
    final specs = <_SafeZoneCircleSpec>[];

    final orderedPatients = PatientMarkerZOrder.sortForRendering(
      state.patients,
      selectedPatientId: state.selectedPatientId,
    );
    for (final patient in orderedPatients) {
      if (!patient.hasSafeZones) continue;

      final shouldShowAllForPatient =
          patient.isOutOfSafeZone || patient.id == state.selectedPatientId;
      if (!shouldShowAllForPatient) continue;

      final isOut = patient.isOutOfSafeZone;
      final editingId = state.editingSafeZone?.id;
      final isSelectedPatient = patient.id == state.selectedPatientId;
      final hasFocusedZone =
          isSelectedPatient &&
          !state.isEditingSafeZone &&
          focusedSafeZoneId != null &&
          patient.safeZones.any((z) => z.id == focusedSafeZoneId);

      for (final zone in patient.safeZones) {
        if (state.isEditingSafeZone &&
            isSelectedPatient &&
            editingId != null &&
            zone.id == editingId) {
          continue;
        }

        final isFocusedZone = hasFocusedZone && zone.id == focusedSafeZoneId;
        final double fillAlpha;
        final double strokeWidth;
        if (hasFocusedZone) {
          fillAlpha = isFocusedZone ? (isOut ? 0.26 : 0.24) : 0.08;
          strokeWidth = isFocusedZone ? 3.5 : 1.5;
        } else {
          fillAlpha = isOut ? 0.22 : 0.18;
          strokeWidth = 2.5;
        }

        final baseColor = isOut ? appColors.danger : appColors.success;
        specs.add(
          _SafeZoneCircleSpec(
            center: MapLibreGeoAdapter.toGeographic(zone.center),
            radiusInMeters: zone.radiusInMeters,
            fillColor: baseColor.withValues(alpha: fillAlpha),
            borderColor: baseColor,
            strokeWidth: strokeWidth,
          ),
        );
      }
    }

    return specs;
  }

  /// Takipçi ve z-order'a göre sıralanmış hasta işaretçilerini içeren
  /// etkileşimli `WidgetLayer` katmanını oluşturur.
  Widget _buildMarkerLayer() {
    final orderedPatients = PatientMarkerZOrder.sortForRendering(
      state.patients
          .where((patient) => patient.currentLocation != null)
          .toList(growable: false),
      selectedPatientId: state.selectedPatientId,
    );

    return WidgetLayer(
      allowInteraction: true,
      markers: [
        if (state.followerLocation != null) _buildFollowerMarker(),
        ...orderedPatients.map(_buildPatientMarker),
      ],
    );
  }

  /// Takipçinin kendi cihaz konumunu gösteren sabit boyutlu marker'ı üretir.
  Marker _buildFollowerMarker() {
    return Marker(
      point: MapLibreGeoAdapter.toGeographic(state.followerLocation!),
      size: const Size(64, 64),
      alignment: Alignment.center,
      rotate: false,
      child: const FollowerLocationMarker(),
    );
  }

  /// Verilen [patient] için zoom seviyesine göre ölçeklenen ve
  /// `RepaintBoundary` ile yalıtılmış işaretçi (marker) nesnesi oluşturur.
  ///
  /// Güvenli bölge düzenleme modunda işaretçiler dokunmayı engellemeyecek
  /// kompakt referans modunda çizilir.
  Marker _buildPatientMarker(PatientEntity patient) {
    final isEditing = state.isEditingSafeZone;
    if (isEditing) {
      return Marker(
        point: MapLibreGeoAdapter.toGeographic(patient.currentLocation!),
        size: const Size(44, 44),
        alignment: Alignment.center,
        rotate: false,
        child: IgnorePointer(
          key: ValueKey('patient_marker_${patient.id}'),
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: mapZoomNotifier,
              builder: (context, zoom, _) {
                final t = ((zoom - 7.0) / 10.5).clamp(0.0, 1.0);
                final compactScale = 0.75 + 0.40 * t;
                return ExpandablePatientMarker(
                  patient: patient,
                  isSelected: false,
                  scale: compactScale,
                  isCompactReference: true,
                  onTap: () {},
                );
              },
            ),
          ),
        ),
      );
    }

    final isSelected = patient.id == state.selectedPatientId;
    final focusFactor =
        (focusedSafeZoneId != null && patient.id == state.selectedPatientId)
        ? 0.78
        : 1.0;

    return Marker(
      point: MapLibreGeoAdapter.toGeographic(patient.currentLocation!),
      size: Size(
        ExpandablePatientMarker.markerWidth(patient),
        ExpandablePatientMarker.markerHeight(patient),
      ),
      alignment: Alignment.bottomCenter,
      rotate: false,
      child: RepaintBoundary(
        key: ValueKey('patient_marker_${patient.id}'),
        child: ValueListenableBuilder<double>(
          valueListenable: mapZoomNotifier,
          builder: (context, zoom, _) {
            // Marker ölçeğini zoom 7.0..17.5 aralığında pürüzsüz enterpolasyonla ayarla.
            final t = ((zoom - 7.0) / 10.5).clamp(0.0, 1.0);
            final markerScale = (0.55 + 0.60 * t) * focusFactor;
            return ExpandablePatientMarker(
              patient: patient,
              isSelected: isSelected,
              scale: markerScale,
              onTap: () => onPatientMarkerTap(patient),
            );
          },
        ),
      ),
    );
  }
}

/// Güvenli bölge çemberlerini MapLibre kamerasının güncel projeksiyonuyla
/// ekran piksel koordinatlarına çevirip `CustomPaint` üzerinde çizen katmandır.
class _SafeZoneCanvasLayer extends StatelessWidget {
  /// Çizilecek güvenli bölge çemberlerinin coğrafi ve stil özellikleri.
  final List<_SafeZoneCircleSpec> specs;

  /// Verilen [specs] listesiyle katmanı oluşturur.
  const _SafeZoneCanvasLayer({required this.specs});

  /// Coğrafi merkezleri ve metre yarıçaplarını ekran piksellerine yansıtır.
  @override
  Widget build(BuildContext context) {
    if (specs.isEmpty) return const SizedBox.shrink();

    final controller = MapController.maybeOf(context);
    final camera = CameraPosition.maybeOf(context);
    if (controller == null || camera == null) {
      return const SizedBox.shrink();
    }

    // Tüm çember merkezlerini tek native köprü çağrısıyla ekran pikseline dönüştür.
    final points = specs.map((s) => s.center).toList(growable: false);
    final offsets = controller.toScreenLocations(points);
    final circles = <_ProjectedSafeZoneCircle>[];

    for (var i = 0; i < specs.length; i++) {
      final spec = specs[i];
      // İlgili enlem ve zoom'da piksel başına düşen metre değerini sorgula.
      final metersPerPixel = controller.getMetersPerPixelAtLatitude(
        spec.center.lat,
      );
      if (metersPerPixel <= 0) continue;

      final radiusPx = spec.radiusInMeters / metersPerPixel;
      if (radiusPx <= 0) continue;

      circles.add(
        _ProjectedSafeZoneCircle(
          center: offsets[i],
          radiusPx: radiusPx,
          fillColor: spec.fillColor,
          borderColor: spec.borderColor,
          strokeWidth: spec.strokeWidth,
        ),
      );
    }

    if (circles.isEmpty) return const SizedBox.shrink();

    return IgnorePointer(
      child: SizedBox.expand(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _SafeZoneCirclePainter(circles: circles),
          ),
        ),
      ),
    );
  }
}

/// Bir güvenli bölge çemberinin projeksiyon öncesi coğrafi ve stil tanımıdır.
class _SafeZoneCircleSpec {
  /// Çemberin MapLibre coğrafi merkezi.
  final Geographic center;

  /// Çemberin gerçek dünya yarıçapı (metre).
  final double radiusInMeters;

  /// Çember iç dolgu rengi.
  final Color fillColor;

  /// Çember kenarlık rengi.
  final Color borderColor;

  /// Kenarlık çizgi kalınlığı (piksel).
  final double strokeWidth;

  /// Güvenli bölge çizim tanımını oluşturur.
  const _SafeZoneCircleSpec({
    required this.center,
    required this.radiusInMeters,
    required this.fillColor,
    required this.borderColor,
    required this.strokeWidth,
  });
}

/// Ekran piksel uzayına dönüştürülmüş tek bir güvenli bölge çemberidir.
class _ProjectedSafeZoneCircle {
  /// Ekran üzerindeki merkez piksel konumu.
  final Offset center;

  /// Ekran üzerindeki piksel yarıçapı.
  final double radiusPx;

  /// Dolgu rengi.
  final Color fillColor;

  /// Kenarlık rengi.
  final Color borderColor;

  /// Kenarlık kalınlığı.
  final double strokeWidth;

  /// Projeksiyonu tamamlanmış çember verisini oluşturur.
  const _ProjectedSafeZoneCircle({
    required this.center,
    required this.radiusPx,
    required this.fillColor,
    required this.borderColor,
    required this.strokeWidth,
  });

  /// Gereksiz repaint'i önlemek için değer tabanlı eşitlik karşılaştırması.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _ProjectedSafeZoneCircle &&
          center == other.center &&
          radiusPx == other.radiusPx &&
          fillColor == other.fillColor &&
          borderColor == other.borderColor &&
          strokeWidth == other.strokeWidth;

  /// Eşitlik karşılaştırmasıyla uyumlu karma kodu.
  @override
  int get hashCode =>
      Object.hash(center, radiusPx, fillColor, borderColor, strokeWidth);
}

/// Projeksiyonu tamamlanmış güvenli bölge çemberlerini tuvale çizen painter'dır.
class _SafeZoneCirclePainter extends CustomPainter {
  /// Çizilecek ekran-uzayı çember listesi.
  final List<_ProjectedSafeZoneCircle> circles;

  /// Verilen [circles] listesiyle painter örneğini oluşturur.
  const _SafeZoneCirclePainter({required this.circles});

  /// Görünür ekran sınırları dışındaki çemberleri eleyerek (viewport culling)
  /// dolgu ve kenarlık çizimlerini gerçekleştirir.
  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()..style = PaintingStyle.stroke;

    for (final circle in circles) {
      // Ekranın tamamen dışında kalan çemberleri çizimden atla.
      final margin = circle.radiusPx + circle.strokeWidth;
      if (circle.center.dx + margin < 0 ||
          circle.center.dx - margin > size.width ||
          circle.center.dy + margin < 0 ||
          circle.center.dy - margin > size.height) {
        continue;
      }

      fillPaint.color = circle.fillColor;
      canvas.drawCircle(circle.center, circle.radiusPx, fillPaint);

      strokePaint
        ..color = circle.borderColor
        ..strokeWidth = circle.strokeWidth;
      canvas.drawCircle(circle.center, circle.radiusPx, strokePaint);
    }
  }

  /// Yalnızca çember listesinin içeriği gerçekten değiştiğinde yeniden çizim yapar.
  @override
  bool shouldRepaint(covariant _SafeZoneCirclePainter oldDelegate) {
    return !listEquals(oldDelegate.circles, circles);
  }
}
