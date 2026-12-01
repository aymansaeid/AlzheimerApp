import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/entities/patient_entity.dart';
import '../bloc/tracker_map_state.dart';

enum InitialCameraSource {
  selectedPatientLocation,
  selectedPatientSafeZones,
  dashboardSummaryLocation,
  alertPatientLocation,
  patientLocation,
  patientSafeZones,
  allPatientsBounds,
  followerLocation,
  fallbackCountry,
}

class InitialMapCameraTarget {
  final LatLng center;
  final double zoom;
  final LatLngBounds? bounds;
  final InitialCameraSource source;

  const InitialMapCameraTarget({
    required this.center,
    required this.zoom,
    this.bounds,
    required this.source,
  });

  bool get isFallback => source == InitialCameraSource.fallbackCountry;
}

class InitialMapCameraResolver {
  InitialMapCameraResolver._();

  static const LatLng turkeyFallbackCenter = LatLng(39.0, 35.2);
  static const double turkeyFallbackZoom = 5.8;
  static const double patientFocusZoom = 15.5;
  static const double followerFocusZoom = 14.5;
  static const double _minDistinctBoundsDistanceMeters = 50.0;
  static const Distance _distance = Distance();

  static LatLngBounds? safeZoneBoundsForPatient(PatientEntity patient) {
    if (!patient.hasSafeZones) return null;

    final points = <LatLng>[
      for (final zone in patient.safeZones) ...[
        _distance.offset(zone.center, zone.radiusInMeters, 0),
        _distance.offset(zone.center, zone.radiusInMeters, 90),
        _distance.offset(zone.center, zone.radiusInMeters, 180),
        _distance.offset(zone.center, zone.radiusInMeters, 270),
      ],
      if (patient.currentLocation != null) patient.currentLocation!,
    ];

    return LatLngBounds.fromPoints(points);
  }

  static bool hasAnyRealTarget(TrackerMapState state) {
    if (state.followerLocation != null) return true;
    return state.patients.any(
      (p) => p.currentLocation != null || p.hasSafeZones,
    );
  }

  static InitialMapCameraTarget? resolve({
    required TrackerMapState mapState,
    String? initialPatientId,
    LatLng? dashboardHintLocation,
    bool allowFallback = false,
  }) {
    final hasExplicitPatientTarget =
        (initialPatientId != null && initialPatientId.isNotEmpty) ||
        mapState.selectedPatientId != null;

    if (hasExplicitPatientTarget) {
      final targetPatient = _findTargetPatient(
        mapState: mapState,
        initialPatientId: initialPatientId,
      );

      if (targetPatient != null) {
        if (targetPatient.currentLocation != null) {
          return InitialMapCameraTarget(
            center: targetPatient.currentLocation!,
            zoom: patientFocusZoom,
            source: InitialCameraSource.selectedPatientLocation,
          );
        }
        if (targetPatient.hasSafeZones) {
          final bounds = safeZoneBoundsForPatient(targetPatient)!;
          return InitialMapCameraTarget(
            center: bounds.center,
            zoom: patientFocusZoom,
            bounds: bounds,
            source: InitialCameraSource.selectedPatientSafeZones,
          );
        }
      } else if (mapState.patients.isEmpty &&
          initialPatientId != null &&
          dashboardHintLocation != null) {
        return InitialMapCameraTarget(
          center: dashboardHintLocation,
          zoom: patientFocusZoom,
          source: InitialCameraSource.dashboardSummaryLocation,
        );
      } else if (initialPatientId != null && !allowFallback) {
        return null;
      }
    }

    if (mapState.followerLocation != null) {
      return InitialMapCameraTarget(
        center: mapState.followerLocation!,
        zoom: followerFocusZoom,
        source: InitialCameraSource.followerLocation,
      );
    }

    if (mapState.followerLocationStatus != FollowerLocationStatus.unavailable) {
      return null;
    }

    if (mapState.patients.isNotEmpty) {
      final alertPatient = mapState.patients.cast<PatientEntity?>().firstWhere(
            (p) => p != null && p.isOutOfSafeZone && p.currentLocation != null,
            orElse: () => null,
          );
      if (alertPatient != null) {
        return InitialMapCameraTarget(
          center: alertPatient.currentLocation!,
          zoom: patientFocusZoom,
          source: InitialCameraSource.alertPatientLocation,
        );
      }

      final locations = mapState.patients
          .where((p) => p.currentLocation != null)
          .map((p) => p.currentLocation!)
          .toList();

      if (locations.length == 1) {
        return InitialMapCameraTarget(
          center: locations.first,
          zoom: patientFocusZoom,
          source: InitialCameraSource.patientLocation,
        );
      }

      if (locations.length > 1) {
        final first = locations.first;
        final allClose = locations.every(
          (loc) =>
              _distance.as(LengthUnit.Meter, first, loc) <=
              _minDistinctBoundsDistanceMeters,
        );
        if (allClose) {
          return InitialMapCameraTarget(
            center: first,
            zoom: patientFocusZoom,
            source: InitialCameraSource.patientLocation,
          );
        }

        final bounds = LatLngBounds.fromPoints(locations);
        return InitialMapCameraTarget(
          center: bounds.center,
          zoom: 12.0,
          bounds: bounds,
          source: InitialCameraSource.allPatientsBounds,
        );
      }

      final safeZonePatient =
          mapState.patients.cast<PatientEntity?>().firstWhere(
                (p) => p != null && p.hasSafeZones,
                orElse: () => null,
              );
      if (safeZonePatient != null) {
        final bounds = safeZoneBoundsForPatient(safeZonePatient)!;
        return InitialMapCameraTarget(
          center: bounds.center,
          zoom: patientFocusZoom,
          bounds: bounds,
          source: InitialCameraSource.patientSafeZones,
        );
      }
    }

    if (allowFallback) {
      return const InitialMapCameraTarget(
        center: turkeyFallbackCenter,
        zoom: turkeyFallbackZoom,
        source: InitialCameraSource.fallbackCountry,
      );
    }

    return null;
  }

  static PatientEntity? _findTargetPatient({
    required TrackerMapState mapState,
    String? initialPatientId,
  }) {
    final selected = mapState.selectedPatient;
    if (selected != null) return selected;

    if (initialPatientId == null || initialPatientId.isEmpty) return null;

    return mapState.patients.cast<PatientEntity?>().firstWhere(
          (p) => p?.id == initialPatientId,
          orElse: () => null,
        );
  }
}
