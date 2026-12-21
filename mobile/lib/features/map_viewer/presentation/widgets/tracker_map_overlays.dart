import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/safe_zone_calculator.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/patient_entity.dart';
import '../../domain/entities/safe_zone_entity.dart';
import '../bloc/tracker_map_bloc.dart';
import '../bloc/tracker_map_event.dart';
import '../bloc/tracker_map_state.dart';
import '../utils/initial_map_camera_resolver.dart';
import '../utils/tracker_map_camera_controller.dart';
import 'map_controls_fab_group.dart';
import 'map_loading_badge.dart';
import 'map_no_location_banner.dart';
import 'map_status_alert_banner.dart';
import 'patient_horizontal_list.dart';
import 'patient_quick_actions_bar.dart';
import 'safe_zone_setup_overlay.dart';

class TrackerMapOverlays extends StatelessWidget {
  static const double _defaultNewSafeZoneRadiusMeters = 150.0;
  static const double _maxInitialSafeZoneRadiusMeters = 1500.0;

  final TrackerMapState state;
  final TrackerMapBloc bloc;
  final TrackerMapCameraController cameraController;
  final double topPadding;
  final bool canManageSelectedPatient;
  final String? focusedSafeZoneId;
  final int savedAlertBannerPage;
  final ValueListenable<double> mapRotationNotifier;
  final ValueListenable<double> safeZoneRadiusNotifier;
  final ValueChanged<String?> onFocusedSafeZoneChanged;
  final ValueChanged<int> onAlertBannerPageChanged;
  final VoidCallback onCenterWithoutLocation;

  const TrackerMapOverlays({
    super.key,
    required this.state,
    required this.bloc,
    required this.cameraController,
    required this.topPadding,
    required this.canManageSelectedPatient,
    required this.focusedSafeZoneId,
    required this.savedAlertBannerPage,
    required this.mapRotationNotifier,
    required this.safeZoneRadiusNotifier,
    required this.onFocusedSafeZoneChanged,
    required this.onAlertBannerPageChanged,
    required this.onCenterWithoutLocation,
  });

  @override
  Widget build(BuildContext context) {
    final selectedPatient = state.selectedPatient;

    return Stack(
      children: [
        if (state.status == TrackerMapStatus.loading && state.patients.isEmpty)
          const MapLoadingBadge(),
        if (!state.isEditingSafeZone && state.patients.isNotEmpty)
          _buildPatientList(context),
        if (!state.isEditingSafeZone &&
            selectedPatient == null &&
            state.patients.isNotEmpty)
          _buildAlertBanner(selectedPatient),
        if (selectedPatient != null && !state.isEditingSafeZone)
          _buildQuickActionsBar(selectedPatient),
        if (!state.isEditingSafeZone) _buildControlsFabGroup(selectedPatient),
        if (state.status == TrackerMapStatus.loaded &&
            !state.isEditingSafeZone &&
            selectedPatient == null &&
            !InitialMapCameraResolver.hasAnyRealTarget(state))
          MapNoLocationBanner(onTap: onCenterWithoutLocation),
        if (state.isEditingSafeZone &&
            selectedPatient != null &&
            canManageSelectedPatient)
          _buildSafeZoneSetupOverlay(selectedPatient),
      ],
    );
  }

  Widget _buildPatientList(BuildContext context) {
    return Positioned(
      top: 8,
      left: 0,
      right: 0,
      child: PatientHorizontalList(
        patients: state.patients,
        selectedPatientId: state.selectedPatientId,
        onPatientTap: (patient) => _handlePatientTap(context, patient),
      ),
    );
  }

  Widget _buildAlertBanner(PatientEntity? selectedPatient) {
    return Positioned(
      top: 115,
      left: 16,
      right: 16,
      child: MapStatusAlertBanner(
        patients: state.patients,
        selectedPatient: selectedPatient,
        initialPage: savedAlertBannerPage,
        onPageChanged: onAlertBannerPageChanged,
        onAlertTap: _handleAlertTap,
      ),
    );
  }

  Widget _buildQuickActionsBar(PatientEntity selectedPatient) {
    final validFocusedId =
        selectedPatient.safeZones.any((z) => z.id == focusedSafeZoneId)
        ? focusedSafeZoneId
        : null;

    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: PatientQuickActionsBar(
        selectedPatient: selectedPatient,
        focusedSafeZoneId: validFocusedId,
        canManageSafeZones: canManageSelectedPatient,
        onClose: _clearPatientSelection,
        onAddSafeZone: () => _handleAddSafeZone(selectedPatient),
        onFocusSafeZone: (zone) => _handleFocusSafeZone(selectedPatient, zone),
        onEditSafeZone: _handleEditSafeZone,
      ),
    );
  }

  Widget _buildControlsFabGroup(PatientEntity? selectedPatient) {
    return MapControlsFabGroup(
      mapRotationNotifier: mapRotationNotifier,
      hasSelectedPatient: selectedPatient != null,
      selectedPatientHasSafeZones: selectedPatient?.hasSafeZones ?? false,
      onResetNorth: cameraController.resetNorth,
      onCenterMyLocation: () {
        if (state.followerLocation != null) {
          cameraController.centerOnFollower(state.followerLocation);
        } else {
          onCenterWithoutLocation();
        }
      },
    );
  }

  Widget _buildSafeZoneSetupOverlay(PatientEntity selectedPatient) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ValueListenableBuilder<double>(
          valueListenable: safeZoneRadiusNotifier,
          builder: (context, radius, child) {
            return SafeZoneSetupOverlay(
              patientName: selectedPatient.name,
              initialName:
                  state.editingSafeZone?.name ??
                  (selectedPatient.hasSafeZones ? '' : 'Ev'),
              currentRadiusInMeters: radius,
              hasExistingSafeZone: state.editingSafeZone != null,
              onCancel: () => bloc.add(const SafeZoneEditModeToggled(false)),
              onRemove: () => bloc.add(
                SafeZoneRemoved(safeZoneId: state.editingSafeZone?.id),
              ),
              onSave: (name) => bloc.add(
                SafeZoneSaved(
                  name: name,
                  center: cameraController.viewportCenter(constraints.biggest),
                  radiusInMeters: radius,
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _handlePatientTap(BuildContext context, PatientEntity patient) {
    final isAlreadySelected = state.selectedPatientId == patient.id;
    final wasFocusedOnSafeZone = focusedSafeZoneId != null;
    if (wasFocusedOnSafeZone) {
      onFocusedSafeZoneChanged(null);
    }
    if (!isAlreadySelected) {
      bloc.add(PatientSelected(patient.id));
    }
    if (patient.currentLocation != null || patient.hasSafeZones) {
      final canToggleOverview =
          isAlreadySelected &&
          !wasFocusedOnSafeZone &&
          patient.hasSafeZones &&
          patient.currentLocation != null;

      if (canToggleOverview) {
        if (cameraController.isPatientOverviewMode) {
          cameraController.focusOnPatientLocation(
            patient,
            topPadding: topPadding,
          );
        } else {
          cameraController.focusOnPatientOverview(
            patient,
            topPadding: topPadding,
          );
        }
      } else {
        cameraController.focusOnPatientLocation(
          patient,
          topPadding: topPadding,
        );
      }
    } else {
      cameraController.isPatientOverviewMode = false;
      AppSnackBar.showInfo(context, '${patient.name} henüz konum göndermedi.');
    }
  }

  void _handleAlertTap(PatientEntity patient) {
    if (focusedSafeZoneId != null) {
      onFocusedSafeZoneChanged(null);
    }
    if (state.selectedPatientId != patient.id) {
      bloc.add(PatientSelected(patient.id));
    }
    if (patient.currentLocation != null || patient.hasSafeZones) {
      cameraController.focusOnPatientLocation(
        patient,
        topPadding: topPadding,
      );
    }
  }

  void _clearPatientSelection() {
    onFocusedSafeZoneChanged(null);
    cameraController.isPatientOverviewMode = false;
    bloc.add(const PatientSelected(null));
  }

  void _handleAddSafeZone(PatientEntity selectedPatient) {
    if (!canManageSelectedPatient) return;
    onFocusedSafeZoneChanged(null);

    final shouldAutoLocate =
        !selectedPatient.hasSafeZones && !cameraController.hasUserInteracted;
    if (shouldAutoLocate) {
      final target =
          selectedPatient.currentLocation ??
          state.followerLocation ??
          cameraController.currentCenter;
      final targetZoom = SafeZoneCalculator.calculateZoomForRadius(
        latitude: target.latitude,
        radiusInMeters: _defaultNewSafeZoneRadiusMeters,
        circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
      );
      cameraController.animatedMapMove(target, targetZoom);
    } else {
      final currentCenter = cameraController.currentCenter;
      final currentRadius = SafeZoneCalculator.calculateRadiusInMeters(
        latitude: currentCenter.latitude,
        zoom: cameraController.currentZoom,
        circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
      );
      if (currentRadius > _maxInitialSafeZoneRadiusMeters) {
        final targetZoom = SafeZoneCalculator.calculateZoomForRadius(
          latitude: currentCenter.latitude,
          radiusInMeters: _defaultNewSafeZoneRadiusMeters,
          circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
        );
        cameraController.animatedMapMove(currentCenter, targetZoom);
      }
    }

    bloc.add(const SafeZoneEditModeToggled(true));
  }

  void _handleFocusSafeZone(
    PatientEntity selectedPatient,
    SafeZoneEntity zone,
  ) {
    if (focusedSafeZoneId == zone.id) {
      onFocusedSafeZoneChanged(null);
      if (cameraController.isPatientOverviewMode) {
        cameraController.focusOnPatientOverview(
          selectedPatient,
          topPadding: topPadding,
        );
      } else {
        cameraController.focusOnPatientLocation(
          selectedPatient,
          topPadding: topPadding,
        );
      }
    } else {
      onFocusedSafeZoneChanged(zone.id);
      cameraController.focusOnSafeZone(zone, topPadding: topPadding);
    }
  }

  void _handleEditSafeZone(SafeZoneEntity zone) {
    if (!canManageSelectedPatient) return;
    onFocusedSafeZoneChanged(null);
    final targetZoom = SafeZoneCalculator.calculateZoomForRadius(
      latitude: zone.center.latitude,
      radiusInMeters: zone.radiusInMeters,
      circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
    );
    cameraController.animatedMapMove(zone.center, targetZoom);
    bloc.add(SafeZoneEditModeToggled(true, editingZone: zone));
  }
}
