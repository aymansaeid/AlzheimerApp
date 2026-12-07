import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/patient_entity.dart';
import '../bloc/tracker_map_state.dart';
import '../utils/initial_map_camera_resolver.dart';
import 'expandable_patient_marker.dart';
import 'follower_location_marker.dart';

class TrackerFlutterMap extends StatelessWidget {
  final MapController mapController;
  final TileLayer tileLayer;
  final InitialMapCameraTarget initialTarget;
  final TrackerMapState state;
  final double topPadding;
  final String? focusedSafeZoneId;
  final ValueListenable<double> mapZoomNotifier;
  final void Function(MapCamera camera, bool hasGesture) onPositionChanged;
  final VoidCallback onTapEmptyMap;
  final VoidCallback onMapReady;
  final ValueChanged<double> onMapRotationChanged;
  final ValueChanged<PatientEntity> onPatientMarkerTap;

  const TrackerFlutterMap({
    super.key,
    required this.mapController,
    required this.tileLayer,
    required this.initialTarget,
    required this.state,
    required this.topPadding,
    required this.focusedSafeZoneId,
    required this.mapZoomNotifier,
    required this.onPositionChanged,
    required this.onTapEmptyMap,
    required this.onMapReady,
    required this.onMapRotationChanged,
    required this.onPatientMarkerTap,
  });

  @override
  Widget build(BuildContext context) {
    final selectedPatient = state.selectedPatient;

    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
        initialCenter: initialTarget.center,
        initialZoom: initialTarget.zoom,
        initialCameraFit: initialTarget.bounds != null
            ? CameraFit.bounds(
                bounds: initialTarget.bounds!,
                padding: EdgeInsets.fromLTRB(
                  36,
                  topPadding,
                  36,
                  selectedPatient != null ? 236 : 96,
                ),
                maxZoom: 16.5,
                minZoom: 3.0,
              )
            : null,
        minZoom: 3.0,
        maxZoom: 19.0,
        cameraConstraint: CameraConstraint.contain(
          bounds: LatLngBounds(
            const LatLng(-85.0, -180.0),
            const LatLng(85.0, 180.0),
          ),
        ),
        onPositionChanged: onPositionChanged,
        onTap: (_, _) => onTapEmptyMap(),
        onMapReady: onMapReady,
        onMapEvent: (_) => onMapRotationChanged(mapController.camera.rotation),
      ),
      children: [
        tileLayer,
        _buildSafeZoneCircleLayer(context),
        _buildMarkerLayer(),
      ],
    );
  }

  Widget _buildSafeZoneCircleLayer(BuildContext context) {
    return CircleLayer(
      circles: state.patients.expand((patient) {
        if (!patient.hasSafeZones) return const <CircleMarker>[];

        final shouldShowAllForPatient =
            patient.isOutOfSafeZone || patient.id == state.selectedPatientId;
        if (!shouldShowAllForPatient) {
          return const <CircleMarker>[];
        }

        final isOut = patient.isOutOfSafeZone;
        final editingId = state.editingSafeZone?.id;
        final isSelectedPatient = patient.id == state.selectedPatientId;
        final hasFocusedZone =
            isSelectedPatient &&
            !state.isEditingSafeZone &&
            focusedSafeZoneId != null &&
            patient.safeZones.any((z) => z.id == focusedSafeZoneId);

        return patient.safeZones
            .where((zone) {
              if (state.isEditingSafeZone &&
                  isSelectedPatient &&
                  editingId != null &&
                  zone.id == editingId) {
                return false;
              }
              return true;
            })
            .map((zone) {
              final isFocusedZone =
                  hasFocusedZone && zone.id == focusedSafeZoneId;
              final double fillAlpha;
              final double strokeWidth;
              if (hasFocusedZone) {
                fillAlpha = isFocusedZone ? (isOut ? 0.26 : 0.24) : 0.08;
                strokeWidth = isFocusedZone ? 3.5 : 1.5;
              } else {
                fillAlpha = isOut ? 0.22 : 0.18;
                strokeWidth = 2.5;
              }

              final baseColor = isOut
                  ? Theme.of(context).appColors.danger
                  : Theme.of(context).appColors.success;

              return CircleMarker(
                point: zone.center,
                radius: zone.radiusInMeters,
                useRadiusInMeter: true,
                color: baseColor.withValues(alpha: fillAlpha),
                borderColor: baseColor,
                borderStrokeWidth: strokeWidth,
              );
            });
      }).toList(),
    );
  }

  Widget _buildMarkerLayer() {
    return MarkerLayer(
      rotate: true,
      markers: [
        if (state.followerLocation != null) _buildFollowerMarker(),
        ...state.patients
            .where((patient) => patient.currentLocation != null)
            .map(_buildPatientMarker),
      ],
    );
  }

  Marker _buildFollowerMarker() {
    return Marker(
      point: state.followerLocation!,
      width: 64,
      height: 64,
      rotate: false,
      child: const FollowerLocationMarker(),
    );
  }

  Marker _buildPatientMarker(PatientEntity patient) {
    final isSelected =
        patient.id == state.selectedPatientId && !state.isEditingSafeZone;

    return Marker(
      point: patient.currentLocation!,
      width: ExpandablePatientMarker.markerWidth(patient),
      height: ExpandablePatientMarker.markerHeight(patient),
      alignment: Alignment.topCenter,
      rotate: true,
      child: ValueListenableBuilder<double>(
        valueListenable: mapZoomNotifier,
        builder: (context, zoom, _) {
          final markerScale = 0.6 + 0.4 * ((zoom - 9.0) / 6.0).clamp(0.0, 1.0);
          return ExpandablePatientMarker(
            patient: patient,
            isSelected: isSelected,
            scale: markerScale,
            onTap: () => onPatientMarkerTap(patient),
          );
        },
      ),
    );
  }
}
