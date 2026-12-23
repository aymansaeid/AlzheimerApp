import 'dart:async';

import 'package:latlong2/latlong.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/patient_entity.dart';
import '../../domain/entities/safe_zone_entity.dart';
import '../bloc/tracker_map_state.dart';
import '../widgets/map_status_alert_banner.dart';
import 'initial_map_camera_resolver.dart';
import 'maplibre_geo_adapter.dart';

/// Harita ekranı (`TrackerMapPage`) için kamera hareketlerini, native GPU
/// animasyonlarını, otomatik odaklamayı ve zoom/yön durumunu yönetir.
///
/// Uzun konum atlamalarında (`> 2500 m`) `CameraAnimation.fly`, kısa mesafe
/// geçişlerinde `CameraAnimation.ease` kullanarak pürüzsüz ve boş kare
/// bırakmayan bir kamera deneyimi sunar.
class TrackerMapCameraController {
  /// Varsayılan odaklanma yakınlaştırma seviyesi.
  static const double defaultFocusZoom =
      InitialMapCameraResolver.followerFocusZoom;

  /// `ease` yerine `fly` animasyonuna geçilen mesafe eşiği (metre).
  static const double _flyAnimationThresholdMeters = 2500.0;

  /// Çoklu nokta veya güvenli bölge bounds sığdırmasında üst zoom sınırı.
  static const double _maxBoundsFitZoom = 15.5;

  /// Tek bir güvenli bölgeye odaklanırken izin verilen en yüksek zoom.
  static const double _maxSafeZoneFocusZoom = 19.0;

  /// İki koordinat arasındaki metre mesafesini ve ofseti hesaplayan yardımcı.
  static const Distance _distance = Distance();

  /// Bağlı widget'ın hâlâ ağaçta olup olmadığını doğrulayan geri çağırım.
  final bool Function() isMounted;

  /// Aktif MapLibre native harita kontrolcüsü.
  MapController? _mapController;

  /// Haritanın ilk çiziminde kilitlenen (latched) başlangıç kamera hedefi.
  InitialMapCameraTarget? initialCameraTarget;

  /// Bilinen son kamera merkez koordinatı.
  LatLng _lastCenter = InitialMapCameraResolver.turkeyFallbackCenter;

  /// Bilinen son zoom seviyesi.
  double _lastZoom = InitialMapCameraResolver.turkeyFallbackZoom;

  /// Bilinen son harita dönme açısı (derece).
  double _lastBearing = 0.0;

  /// MapLibre kontrolcüsünün hazır olup olmadığı.
  bool isMapReady = false;

  /// İlk otomatik odaklama işleminin tamamlanıp tamamlanmadığı.
  bool hasAutoCentered = false;

  /// Kullanıcının haritayı elle kaydırıp/yakınlaştırıp etkileşime girip girmediği.
  bool hasUserInteracted = false;

  /// Kameranın o an takipçi konumuna kilitli olup olmadığı.
  bool isCenteredOnFollower = false;

  /// [isMounted] kontrol geri çağırımıyla kamera yöneticisini başlatır.
  TrackerMapCameraController({required this.isMounted});

  /// MapLibre'den gelen [controller] örneğini bağlar ve ilk kamera anlık
  /// görüntüsünü günceller.
  void attachController(MapController controller) {
    _mapController = controller;
    final cam = controller.camera;
    if (cam != null) {
      _lastCenter = MapLibreGeoAdapter.toLatLng(cam.center);
      _lastZoom = cam.zoom;
      _lastBearing = cam.bearing;
    }
  }

  /// Her kamera hareketinde son [center], [zoom] ve [bearing] bilgisini
  /// bellekte senkron tutar.
  void updateCameraSnapshot({
    required LatLng center,
    required double zoom,
    required double bearing,
  }) {
    _lastCenter = center;
    _lastZoom = zoom;
    _lastBearing = bearing;
  }

  /// Haritanın güncel merkez koordinatı.
  LatLng get currentCenter {
    final cam = _mapController?.camera;
    if (cam != null) {
      return MapLibreGeoAdapter.toLatLng(cam.center);
    }
    return _lastCenter;
  }

  /// Haritanın güncel zoom seviyesi.
  double get currentZoom => _mapController?.camera?.zoom ?? _lastZoom;

  /// Haritanın güncel kuzey açısı (bearing, derece).
  double get currentBearing => _mapController?.camera?.bearing ?? _lastBearing;

  /// Aktif kamera padding değerinden etkilenmeden ekranın geometrik ortasına
  /// karşılık gelen gerçek coğrafi koordinatı döndürür.
  ///
  /// Güvenli bölge kurulum çemberinin tam ortasındaki koordinatı almak için
  /// kullanılır.
  LatLng viewportCenter(Size viewportSize) {
    final controller = _mapController;
    if (controller != null &&
        viewportSize.width > 0 &&
        viewportSize.height > 0) {
      try {
        final centerGeo = controller.toLngLat(
          Offset(viewportSize.width / 2.0, viewportSize.height / 2.0),
        );
        return MapLibreGeoAdapter.toLatLng(centerGeo);
      } catch (_) {}
    }
    return currentCenter;
  }

  /// Harita kamerasına uygulanmış aktif padding değerini sıfırlar.
  void clearCameraPadding() {
    final controller = _mapController;
    if (controller == null || !isMounted()) return;
    unawaited(
      controller.moveCamera(
        const CameraUpdate.position(padding: EdgeInsets.zero),
      ),
    );
  }

  /// Üstte gösterilen uyarı banner sayısına göre dinamik üst padding değerini
  /// hesaplar; böylece odaklanan konum banner altında kalmaz.
  double topBannerPadding(TrackerMapState state) {
    final alerts = MapStatusAlertBanner.resolveAlerts(
      patients: state.patients,
      selectedPatient: state.selectedPatient,
    );
    if (alerts.length > 1) return 190;
    if (alerts.length == 1) return 175;
    return 120;
  }

  /// Harita ilk kez oluşturulurken başlangıç hedefini çözer ve bir kez
  /// kilitler ([initialCameraTarget]).
  ///
  /// Uygun bir hedef henüz yoksa `null` döndürür; böylece `TrackerMapPage`
  /// geçici olarak yükleme ekranı gösterip haritanın yanlış konumda açılmasını
  /// önler.
  InitialMapCameraTarget? resolveOrLatchInitialTarget(
    TrackerMapState state, {
    required String? initialPatientId,
    required LatLng? dashboardHint,
    required ValueNotifier<double> mapZoomNotifier,
  }) {
    if (initialCameraTarget != null) {
      return initialCameraTarget;
    }

    final allowFallback =
        state.status == TrackerMapStatus.loaded ||
        state.status == TrackerMapStatus.failure;
    final resolved = InitialMapCameraResolver.resolve(
      mapState: state,
      initialPatientId: initialPatientId,
      dashboardHintLocation: dashboardHint,
      allowFallback: allowFallback,
    );
    if (resolved == null) return null;

    initialCameraTarget = resolved;
    _lastCenter = resolved.center;
    _lastZoom = resolved.zoom;
    mapZoomNotifier.value = resolved.zoom;
    isCenteredOnFollower =
        resolved.source == InitialCameraSource.followerLocation;
    hasAutoCentered =
        !resolved.isFallback &&
        resolved.source != InitialCameraSource.dashboardSummaryLocation;
    return resolved;
  }

  /// Harita hazırsa ve [patientId] listede varsa kamerayı ilgili hastaya odaklar.
  void focusPatientIfReady(TrackerMapState state, String patientId) {
    if (!isMapReady) return;
    final target = state.patients.cast<PatientEntity?>().firstWhere(
      (p) => p?.id == patientId,
      orElse: () => null,
    );
    if (target != null) {
      focusOnPatientLocation(target, topPadding: topBannerPadding(state));
    }
  }

  /// Kamerayı [patient] hastasının anlık konumuna animasyonlu biçimde taşır.
  ///
  /// Mevcut zoom hasta odak seviyesinin altındaysa en az
  /// [InitialMapCameraResolver.patientFocusZoom] değerine yaklaştırılır.
  void focusOnPatientLocation(
    PatientEntity patient, {
    required double topPadding,
  }) {
    if (!isMapReady) return;
    isCenteredOnFollower = false;

    if (patient.currentLocation != null) {
      final zoom = currentZoom;
      animatedMapMove(
        patient.currentLocation!,
        zoom < InitialMapCameraResolver.patientFocusZoom
            ? InitialMapCameraResolver.patientFocusZoom
            : zoom,
      );
    }
  }

  /// Kamerayı seçilen [zone] güvenli bölgesinin dört uç noktasını ekrana
  /// sığdıracak şekilde animasyonlu biçimde odaklar.
  void focusOnSafeZone(
    SafeZoneEntity zone, {
    required double topPadding,
  }) {
    if (!isMapReady) return;
    isCenteredOnFollower = false;

    final points = <LatLng>[
      _distance.offset(zone.center, zone.radiusInMeters, 0),
      _distance.offset(zone.center, zone.radiusInMeters, 90),
      _distance.offset(zone.center, zone.radiusInMeters, 180),
      _distance.offset(zone.center, zone.radiusInMeters, 270),
    ];

    animatedBoundsMove(
      MapGeoBounds.fromPoints(points),
      padding: EdgeInsets.fromLTRB(36, topPadding, 36, 236),
      maxZoom: _maxSafeZoneFocusZoom,
    );
  }

  /// Kullanıcı henüz haritayla etkileşime girmediyse ve güvenli bölge
  /// düzenlenmiyorsa, gerçek veri geldiğinde kamerayı bir kez otomatik odaklar.
  void tryAutoCenter(
    TrackerMapState state, {
    required String? initialPatientId,
  }) {
    if (hasAutoCentered ||
        !isMapReady ||
        hasUserInteracted ||
        state.isEditingSafeZone) {
      return;
    }

    final allowFallback =
        state.status == TrackerMapStatus.loaded ||
        state.status == TrackerMapStatus.failure;
    final target = InitialMapCameraResolver.resolve(
      mapState: state,
      initialPatientId: initialPatientId,
      allowFallback: allowFallback,
    );
    if (target == null || target.isFallback) return;

    // Dashboard ipucu zaten hedefe 50m'den yakınsa gereksiz ikinci animasyon yapma.
    if (initialCameraTarget?.source ==
            InitialCameraSource.dashboardSummaryLocation &&
        target.bounds == null) {
      final deltaMeters = _distance.as(
        LengthUnit.Meter,
        currentCenter,
        target.center,
      );
      if (deltaMeters < 50.0) {
        hasAutoCentered = true;
        return;
      }
    }

    hasAutoCentered = true;

    if (target.bounds != null) {
      animatedBoundsMove(
        target.bounds!,
        padding: EdgeInsets.fromLTRB(
          36,
          topBannerPadding(state),
          36,
          state.selectedPatient != null ? 236 : 96,
        ),
      );
    } else {
      animatedMapMove(target.center, target.zoom);
    }
  }

  /// Devam eden herhangi bir native kamera animasyonunu anında durdurur.
  void cancelActiveMoveAnimation() {
    final controller = _mapController;
    if (controller == null || !isMounted()) return;
    unawaited(controller.stopCamera());
  }

  /// Mesafeye göre en uygun native GPU animasyon profilini seçer.
  ///
  /// 2500 m üzerindeki sıçramalarda `fly` (1400 ms) geçişi kullanarak ani
  /// kare değişimi ve boş tile hissini azaltır; kısa mesafelerde `ease` (550 ms)
  /// tercih eder.
  CameraAnimation _animationForDistance(double distanceMeters) {
    if (distanceMeters > _flyAnimationThresholdMeters) {
      return const CameraAnimation.fly(
        duration: Duration(milliseconds: 1400),
      );
    }
    return const CameraAnimation.ease(
      duration: Duration(milliseconds: 550),
      curve: Curves.fastOutSlowIn,
    );
  }

  /// Kamerayı [destLocation] koordinatına ve [destZoom] seviyesine mesafeye
  /// duyarlı native animasyonla taşır.
  void animatedMapMove(
    LatLng destLocation,
    double destZoom, {
    double? destRotation,
  }) {
    final controller = _mapController;
    if (controller == null || !isMounted()) return;

    final distanceMeters = _distance.as(
      LengthUnit.Meter,
      currentCenter,
      destLocation,
    );

    unawaited(
      controller.animateCamera(
        CameraUpdate.position(
          center: MapLibreGeoAdapter.toGeographic(destLocation),
          zoom: destZoom,
          bearing: destRotation,
          pitch: 0.0,
          padding: EdgeInsets.zero,
        ),
        animation: _animationForDistance(distanceMeters),
      ),
    );
  }

  /// Kamerayı verilen [bounds] sınır kutusunu [padding] boşluklarıyla ekrana
  /// sığdıracak şekilde animasyonlu olarak taşır.
  void animatedBoundsMove(
    MapGeoBounds bounds, {
    required EdgeInsets padding,
    double maxZoom = _maxBoundsFitZoom,
  }) {
    final controller = _mapController;
    if (controller == null || !isMounted()) return;

    final distanceMeters = _distance.as(
      LengthUnit.Meter,
      currentCenter,
      bounds.center,
    );

    unawaited(
      controller.animateCamera(
        CameraUpdate.bounds(
          bounds.toGeoBox(),
          padding: padding,
          maxZoom: maxZoom,
          pitch: 0.0,
        ),
        animation: _animationForDistance(distanceMeters),
      ),
    );
  }

  /// Haritanın dönüş açısını yumuşak animasyonla tekrar kuzeye (`0°`) hizalar.
  void resetNorth() {
    final controller = _mapController;
    if (controller == null || !isMounted()) return;

    unawaited(
      controller.animateCamera(
        const CameraUpdate.position(bearing: 0.0, pitch: 0.0),
        animation: const CameraAnimation.ease(
          duration: Duration(milliseconds: 350),
          curve: Curves.fastOutSlowIn,
        ),
      ),
    );
  }

  /// Kamerayı takipçinin [followerLocation] konumuna ortalar; zaten merkezdeyse
  /// zoom seviyesini en az `15.0` değerine yaklaştırır.
  void centerOnFollower(LatLng? followerLocation) {
    final controller = _mapController;
    if (followerLocation == null || !isMapReady || controller == null) return;

    final centerPx = controller.toScreenLocation(
      MapLibreGeoAdapter.toGeographic(currentCenter),
    );
    final followerPx = controller.toScreenLocation(
      MapLibreGeoAdapter.toGeographic(followerLocation),
    );
    final isAlreadyCentered = (centerPx - followerPx).distance <= 12.0;
    final zoom = currentZoom;

    if (!isCenteredOnFollower && !isAlreadyCentered) {
      isCenteredOnFollower = true;
      animatedMapMove(followerLocation, zoom);
    } else {
      isCenteredOnFollower = true;
      final targetZoom = zoom < 15.0 ? 15.0 : zoom;
      animatedMapMove(followerLocation, targetZoom);
    }
  }

  /// Native harita kontrolcüsü referansını serbest bırakır.
  void dispose() {
    _mapController = null;
  }
}
