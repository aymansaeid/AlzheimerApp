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

/// Manages camera movements, native GPU animations, auto-centering, and
/// zoom/focus state for [TrackerMapPage].
class TrackerMapCameraController {
  static const double defaultFocusZoom =
      InitialMapCameraResolver.followerFocusZoom;
  static const double _flyAnimationThresholdMeters = 2500.0;
  static const double _maxBoundsFitZoom = 15.5;
  static const double _maxSafeZoneFocusZoom = 19.0;
  static const Distance _distance = Distance();

  final bool Function() isMounted;

  MapController? _mapController;
  InitialMapCameraTarget? initialCameraTarget;

  LatLng _lastCenter = InitialMapCameraResolver.turkeyFallbackCenter;
  double _lastZoom = InitialMapCameraResolver.turkeyFallbackZoom;
  double _lastBearing = 0.0;

  bool isMapReady = false;
  bool hasAutoCentered = false;
  bool hasUserInteracted = false;
  bool isCenteredOnFollower = false;
  bool isPatientOverviewMode = false;

  TrackerMapCameraController({required this.isMounted});

  void attachController(MapController controller) {
    _mapController = controller;
    final cam = controller.camera;
    if (cam != null) {
      _lastCenter = MapLibreGeoAdapter.toLatLng(cam.center);
      _lastZoom = cam.zoom;
      _lastBearing = cam.bearing;
    }
  }

  void updateCameraSnapshot({
    required LatLng center,
    required double zoom,
    required double bearing,
  }) {
    _lastCenter = center;
    _lastZoom = zoom;
    _lastBearing = bearing;
  }

  LatLng get currentCenter {
    final cam = _mapController?.camera;
    if (cam != null) {
      return MapLibreGeoAdapter.toLatLng(cam.center);
    }
    return _lastCenter;
  }

  double get currentZoom => _mapController?.camera?.zoom ?? _lastZoom;

  double get currentBearing => _mapController?.camera?.bearing ?? _lastBearing;

  /// Returns the exact geographic coordinate at the geometric center of the
  /// map viewport, unaffected by any active [CameraPosition.padding].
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

  void clearCameraPadding() {
    final controller = _mapController;
    if (controller == null || !isMounted()) return;
    unawaited(
      controller.moveCamera(
        const CameraUpdate.position(padding: EdgeInsets.zero),
      ),
    );
  }

  double topBannerPadding(TrackerMapState state) {
    final alerts = MapStatusAlertBanner.resolveAlerts(
      patients: state.patients,
      selectedPatient: state.selectedPatient,
    );
    if (alerts.length > 1) return 190;
    if (alerts.length == 1) return 175;
    return 120;
  }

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
    isPatientOverviewMode =
        resolved.source == InitialCameraSource.selectedPatientSafeZones ||
        resolved.source == InitialCameraSource.patientSafeZones;
    return resolved;
  }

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

  void focusOnPatientLocation(
    PatientEntity patient, {
    required double topPadding,
  }) {
    if (!isMapReady) return;
    isCenteredOnFollower = false;

    if (patient.currentLocation != null) {
      isPatientOverviewMode = false;
      final zoom = currentZoom;
      animatedMapMove(
        patient.currentLocation!,
        zoom < InitialMapCameraResolver.patientFocusZoom
            ? InitialMapCameraResolver.patientFocusZoom
            : zoom,
      );
      return;
    }

    if (patient.hasSafeZones) {
      focusOnPatientOverview(patient, topPadding: topPadding);
    }
  }

  void focusOnPatientOverview(
    PatientEntity patient, {
    required double topPadding,
  }) {
    if (!isMapReady) return;
    isCenteredOnFollower = false;

    final bounds = InitialMapCameraResolver.safeZoneBoundsForPatient(patient);
    if (bounds != null) {
      isPatientOverviewMode = true;
      animatedBoundsMove(
        bounds,
        padding: EdgeInsets.fromLTRB(36, topPadding, 36, 236),
      );
      return;
    }

    focusOnPatientLocation(patient, topPadding: topPadding);
  }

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
    isPatientOverviewMode =
        target.source == InitialCameraSource.selectedPatientSafeZones ||
        target.source == InitialCameraSource.patientSafeZones;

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

  void cancelActiveMoveAnimation() {
    final controller = _mapController;
    if (controller == null || !isMounted()) return;
    unawaited(controller.stopCamera());
  }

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

  void dispose() {
    _mapController = null;
  }
}
