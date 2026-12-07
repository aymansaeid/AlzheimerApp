import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/patient_entity.dart';
import '../../domain/entities/safe_zone_entity.dart';
import '../bloc/tracker_map_state.dart';
import '../widgets/map_status_alert_banner.dart';
import 'initial_map_camera_resolver.dart';

/// Manages camera movements, animations, auto-centering, and zoom/focus state
/// for [TrackerMapPage].
class TrackerMapCameraController {
  static const double defaultFocusZoom =
      InitialMapCameraResolver.followerFocusZoom;
  static const double _maxAnimatedMoveDistanceMeters = 2500.0;

  final MapController mapController = MapController();
  final TickerProvider vsync;
  final bool Function() isMounted;

  AnimationController? _activeMoveController;
  InitialMapCameraTarget? initialCameraTarget;

  bool isMapReady = false;
  bool hasAutoCentered = false;
  bool hasUserInteracted = false;
  bool isCenteredOnFollower = false;
  bool isPatientOverviewMode = false;

  TrackerMapCameraController({
    required this.vsync,
    required this.isMounted,
  });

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
      final currentZoom = mapController.camera.zoom;
      animatedMapMove(
        patient.currentLocation!,
        currentZoom < 15.5 ? 15.5 : currentZoom,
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

    if (patient.hasSafeZones) {
      isPatientOverviewMode = true;
      const distance = Distance();
      final points = <LatLng>[
        for (final zone in patient.safeZones) ...[
          distance.offset(zone.center, zone.radiusInMeters, 0),
          distance.offset(zone.center, zone.radiusInMeters, 90),
          distance.offset(zone.center, zone.radiusInMeters, 180),
          distance.offset(zone.center, zone.radiusInMeters, 270),
        ],
        if (patient.currentLocation != null) patient.currentLocation!,
      ];

      final bounds = LatLngBounds.fromPoints(points);
      final fitted = CameraFit.bounds(
        bounds: bounds,
        padding: EdgeInsets.fromLTRB(36, topPadding, 36, 236),
        maxZoom: 16.5,
        minZoom: 3.0,
      ).fit(mapController.camera);

      animatedMapMove(fitted.center, fitted.zoom);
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

    const distance = Distance();
    final points = <LatLng>[
      distance.offset(zone.center, zone.radiusInMeters, 0),
      distance.offset(zone.center, zone.radiusInMeters, 90),
      distance.offset(zone.center, zone.radiusInMeters, 180),
      distance.offset(zone.center, zone.radiusInMeters, 270),
    ];

    final bounds = LatLngBounds.fromPoints(points);
    final fitted = CameraFit.bounds(
      bounds: bounds,
      padding: EdgeInsets.fromLTRB(36, topPadding, 36, 236),
      maxZoom: 16.5,
      minZoom: 3.0,
    ).fit(mapController.camera);

    animatedMapMove(fitted.center, fitted.zoom);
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
      final deltaMeters = const Distance().as(
        LengthUnit.Meter,
        mapController.camera.center,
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
      final fitted = CameraFit.bounds(
        bounds: target.bounds!,
        padding: EdgeInsets.fromLTRB(
          36,
          topBannerPadding(state),
          36,
          state.selectedPatient != null ? 236 : 96,
        ),
        maxZoom: 16.5,
        minZoom: 3.0,
      ).fit(mapController.camera);
      animatedMapMove(fitted.center, fitted.zoom);
    } else {
      animatedMapMove(target.center, target.zoom);
    }
  }

  void cancelActiveMoveAnimation() {
    final active = _activeMoveController;
    if (active != null) {
      _activeMoveController = null;
      active.stop();
      active.dispose();
    }
  }

  void animatedMapMove(
    LatLng destLocation,
    double destZoom, {
    double? destRotation,
  }) {
    cancelActiveMoveAnimation();

    final camera = mapController.camera;

    double startRotation = camera.rotation % 360;
    if (startRotation > 180) startRotation -= 360;
    if (startRotation < -180) startRotation += 360;

    final double targetRotation = destRotation ?? startRotation;

    final distanceMeters = const Distance().as(
      LengthUnit.Meter,
      camera.center,
      destLocation,
    );
    if (distanceMeters > _maxAnimatedMoveDistanceMeters) {
      mapController.moveAndRotate(destLocation, destZoom, targetRotation);
      return;
    }

    final latTween = Tween<double>(
      begin: camera.center.latitude,
      end: destLocation.latitude,
    );
    final lngTween = Tween<double>(
      begin: camera.center.longitude,
      end: destLocation.longitude,
    );
    final zoomTween = Tween<double>(
      begin: camera.zoom,
      end: destZoom,
    );
    final rotateTween = Tween<double>(
      begin: startRotation,
      end: targetRotation,
    );

    final controller = AnimationController(
      duration: const Duration(milliseconds: 320),
      vsync: vsync,
    );
    _activeMoveController = controller;

    final Animation<double> animation = CurvedAnimation(
      parent: controller,
      curve: Curves.fastOutSlowIn,
    );

    controller.addListener(() {
      if (!isMounted() || _activeMoveController != controller) return;
      mapController.moveAndRotate(
        LatLng(latTween.evaluate(animation), lngTween.evaluate(animation)),
        zoomTween.evaluate(animation),
        rotateTween.evaluate(animation),
      );
    });

    animation.addStatusListener((status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        if (_activeMoveController == controller) {
          _activeMoveController = null;
          controller.dispose();
        }
      }
    });

    controller.forward();
  }

  void resetNorth() {
    animatedMapMove(
      mapController.camera.center,
      mapController.camera.zoom,
      destRotation: 0.0,
    );
  }

  void centerOnFollower(LatLng? followerLocation) {
    if (followerLocation == null || !isMapReady) return;

    final camera = mapController.camera;
    final centerPx = camera.projectAtZoom(camera.center);
    final followerPx = camera.projectAtZoom(followerLocation);
    final isAlreadyCentered = (centerPx - followerPx).distance <= 12.0;

    if (!isCenteredOnFollower && !isAlreadyCentered) {
      isCenteredOnFollower = true;
      animatedMapMove(followerLocation, camera.zoom);
    } else {
      isCenteredOnFollower = true;
      final targetZoom = camera.zoom < 16.0 ? 16.0 : camera.zoom;
      animatedMapMove(followerLocation, targetZoom);
    }
  }

  void dispose() {
    cancelActiveMoveAnimation();
  }
}
