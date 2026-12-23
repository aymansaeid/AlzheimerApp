import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/utils/safe_zone_calculator.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../../location_tracking/data/services/location_permission_service.dart';
import '../../../notifications/domain/entities/notification_payload.dart';
import '../../../notifications/service/notification_service.dart';
import '../bloc/tracker_map_bloc.dart';
import '../bloc/tracker_map_event.dart';
import '../bloc/tracker_map_state.dart';
import '../utils/initial_map_camera_resolver.dart';
import '../utils/tracker_map_camera_controller.dart';
import '../widgets/caregiver_location_permission_sheet.dart';
import '../widgets/map_initial_loading_view.dart';
import '../widgets/safe_zone_setup_overlay.dart';
import '../widgets/tracker_flutter_map.dart';
import '../widgets/tracker_map_overlays.dart';

class TrackerMapPage extends StatelessWidget {
  final String? initialPatientId;

  const TrackerMapPage({super.key, this.initialPatientId});

  @override
  Widget build(BuildContext context) {
    TrackerMapBloc? existingBloc;
    try {
      existingBloc = context.read<TrackerMapBloc>();
    } catch (_) {}

    if (existingBloc != null) {
      return _TrackerMapView(initialPatientId: initialPatientId);
    }

    return BlocProvider(
      create: (_) => getIt<TrackerMapBloc>(),
      child: _TrackerMapView(initialPatientId: initialPatientId),
    );
  }
}

class _TrackerMapView extends StatefulWidget {
  final String? initialPatientId;

  const _TrackerMapView({this.initialPatientId});

  @override
  State<_TrackerMapView> createState() => _TrackerMapViewState();
}

class _TrackerMapViewState extends State<_TrackerMapView>
    with WidgetsBindingObserver {
  final LocationPermissionService _locationPermissionService =
      getIt<LocationPermissionService>();

  late final TrackerMapCameraController _cameraController;

  final ValueNotifier<double> _mapRotationNotifier = ValueNotifier(0.0);
  final ValueNotifier<double> _mapZoomNotifier = ValueNotifier(
    InitialMapCameraResolver.followerFocusZoom,
  );
  final ValueNotifier<double> _safeZoneRadiusNotifier = ValueNotifier(0.0);

  bool _hasShownInitialFailure = false;
  bool _hasPromptedLocation = false;
  bool _wasEditingSafeZone = false;
  String? _focusedSafeZoneId;
  String? _pendingNotificationFocusPatientId;
  int _savedAlertBannerPage = 0;
  StreamSubscription<NotificationPayload>? _notificationTapSubscription;

  /// Yaşam döngüsü gözlemcisini, kamera yöneticisini ve bildirim tıklama
  /// odaklanma dinleyicisini kurar; harita ilk yüklemesini tetikler.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cameraController = TrackerMapCameraController(
      isMounted: () => mounted,
    );
    _notificationTapSubscription = getIt<NotificationService>()
        .onNotificationTap
        .listen(_onNotificationTap);

    final bloc = context.read<TrackerMapBloc>();
    if (bloc.state.status == TrackerMapStatus.initial) {
      bloc.add(TrackerMapStarted(initialPatientId: widget.initialPatientId));
    } else if (widget.initialPatientId != null) {
      bloc.add(PatientSelected(widget.initialPatientId));
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _checkFollowerLocationPermission(promptIfDenied: true),
    );
  }

  /// Konum veya güvenli bölge bildirimine tıklandığında ilgili hastayı seçip
  /// harita kamerasını o hastaya odaklar.
  void _onNotificationTap(NotificationPayload payload) {
    if (!mounted) return;
    if (payload.actionType != NotificationActionType.safeZoneExit &&
        payload.actionType != NotificationActionType.safeZoneReturn &&
        payload.actionType != NotificationActionType.locationLost &&
        payload.actionType != NotificationActionType.locationRestored &&
        payload.actionType != NotificationActionType.emergencySos) {
      return;
    }
    final patientId = payload.patientId;
    if (patientId == null || patientId.isEmpty) return;

    final bloc = context.read<TrackerMapBloc>();
    if (_focusedSafeZoneId != null) {
      setState(() => _focusedSafeZoneId = null);
    }
    if (bloc.state.selectedPatientId != patientId) {
      bloc.add(PatientSelected(patientId));
    }

    _pendingNotificationFocusPatientId = patientId;
    _cameraController.focusPatientIfReady(
      bloc.state,
      patientId,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkFollowerLocationPermission(promptIfDenied: false);
    }
  }

  /// Takipçinin kendi konum iznini (`requireAlways: false`) denetler; izin
  /// varsa GPS akışını başlatır, yoksa gerekirse izin alt sayfasını açar.
  Future<void> _checkFollowerLocationPermission({
    required bool promptIfDenied,
  }) async {
    final status = await _locationPermissionService.checkStatus(
      requireAlways: false,
    );
    if (!mounted) return;

    if (status == LocationAccessStatus.granted) {
      final mapState = context.read<TrackerMapBloc>().state;
      if (mapState.followerLocation == null &&
          mapState.followerLocationStatus != FollowerLocationStatus.resolving) {
        context.read<TrackerMapBloc>().add(
          const FollowerLocationTrackingRequested(),
        );
      }
      return;
    }

    if (promptIfDenied && !_hasPromptedLocation) {
      _hasPromptedLocation = true;
      final granted = await _showLocationPermissionSheet(status);
      if (granted == true && mounted) {
        context.read<TrackerMapBloc>().add(
          const FollowerLocationTrackingRequested(),
        );
      }
    }
  }

  Future<void> _handleCenterWithoutLocation() async {
    final status = await _locationPermissionService.checkStatus(
      requireAlways: false,
    );
    if (!mounted) return;

    if (status == LocationAccessStatus.granted) {
      context.read<TrackerMapBloc>().add(
        const FollowerLocationTrackingRequested(),
      );
      AppSnackBar.showInfo(context, 'Konumunuz alınıyor...');
      return;
    }

    final granted = await _showLocationPermissionSheet(status);
    if (granted == true && mounted) {
      context.read<TrackerMapBloc>().add(
        const FollowerLocationTrackingRequested(),
      );
    }
  }

  Future<bool?> _showLocationPermissionSheet(LocationAccessStatus status) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CaregiverLocationPermissionSheet(
        initialStatus: status,
        permissionService: _locationPermissionService,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant _TrackerMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPatientId != null &&
        widget.initialPatientId != oldWidget.initialPatientId) {
      final bloc = context.read<TrackerMapBloc>();
      bloc.add(PatientSelected(widget.initialPatientId));
      _cameraController.focusPatientIfReady(
        bloc.state,
        widget.initialPatientId!,
      );
    }
  }

  @override
  void dispose() {
    _cameraController.dispose();
    _notificationTapSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _mapRotationNotifier.dispose();
    _mapZoomNotifier.dispose();
    _safeZoneRadiusNotifier.dispose();
    super.dispose();
  }

  String _watchAdminPatientIdsKey(BuildContext context) {
    try {
      return context.select<DashboardBloc, String>((bloc) {
        final dashboardState = bloc.state;
        final patients = switch (dashboardState) {
          DashboardLoaded() => dashboardState.patients,
          DashboardLoading() => dashboardState.patients,
          DashboardError() => dashboardState.patients,
          _ => null,
        };
        if (patients == null || patients.isEmpty) return '';
        final ids =
            patients
                .where((p) => p.isPrimaryAdmin)
                .map((p) => p.patientId)
                .toList()
              ..sort();
        return ids.join(',');
      });
    } catch (_) {
      return '';
    }
  }

  /// Harita ilk açılırken tam liste yüklenmeden önce dashboard özetindeki son
  /// konum bilgisini geçici kamera ipucu olarak okur.
  LatLng? _readDashboardHintLocation(BuildContext context) {
    final targetId = widget.initialPatientId;
    if (targetId == null || targetId.isEmpty) return null;

    try {
      final dashboardState = context.read<DashboardBloc>().state;
      if (dashboardState is DashboardLoaded &&
          dashboardState.summary.patientId == targetId &&
          dashboardState.summary.lastLatitude != null &&
          dashboardState.summary.lastLongitude != null) {
        return LatLng(
          dashboardState.summary.lastLatitude!,
          dashboardState.summary.lastLongitude!,
        );
      }
    } catch (_) {}
    return null;
  }

  /// BLoC durum değişimlerinde güvenli bölge yarıçapını, ilk otomatik
  /// odaklamayı, bekleyen bildirim odağını ve hata snackbar'larını yönetir.
  void _onBlocStateChanged(BuildContext context, TrackerMapState state) {
    if (state.isEditingSafeZone && !_wasEditingSafeZone) {
      final editingZone = state.editingSafeZone;
      _safeZoneRadiusNotifier.value = editingZone != null
          ? editingZone.radiusInMeters
          : SafeZoneCalculator.calculateRadiusInMeters(
              latitude: _cameraController.currentCenter.latitude,
              zoom: _cameraController.currentZoom,
              circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
            );
    }
    _wasEditingSafeZone = state.isEditingSafeZone;

    if (state.status == TrackerMapStatus.loaded) {
      _hasShownInitialFailure = false;
      _cameraController.tryAutoCenter(
        state,
        initialPatientId: widget.initialPatientId,
      );
      final pendingId = _pendingNotificationFocusPatientId;
      if (pendingId != null && _cameraController.isMapReady) {
        _pendingNotificationFocusPatientId = null;
        _cameraController.focusPatientIfReady(state, pendingId);
      }
    } else if (state.followerLocation != null) {
      _cameraController.tryAutoCenter(
        state,
        initialPatientId: widget.initialPatientId,
      );
    }

    if (state.status == TrackerMapStatus.failure &&
        state.patients.isEmpty &&
        state.errorMessage != null &&
        !_hasShownInitialFailure) {
      _hasShownInitialFailure = true;
      AppSnackBar.showError(context, state.errorMessage!);
    }

    if (state.actionErrorMessage != null) {
      AppSnackBar.showError(context, state.actionErrorMessage!);
      context.read<TrackerMapBloc>().add(const TrackerMapErrorCleared());
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminPatientIdsKey = _watchAdminPatientIdsKey(context);
    final adminPatientIds = adminPatientIdsKey.isEmpty
        ? const <String>{}
        : adminPatientIdsKey.split(',').toSet();

    return Scaffold(
      appBar: AppBar(title: const Text('Takipçi Haritası')),
      body: BlocConsumer<TrackerMapBloc, TrackerMapState>(
        listener: _onBlocStateChanged,
        builder: (context, state) {
          // Başlangıç hedefi netleşmeden MapLibreMap'i oluşturma; ani konum atlamasını önler.
          final initialTarget = _cameraController.resolveOrLatchInitialTarget(
            state,
            initialPatientId: widget.initialPatientId,
            dashboardHint: _readDashboardHintLocation(context),
            mapZoomNotifier: _mapZoomNotifier,
          );
          if (initialTarget == null) {
            return const MapInitialLoadingView();
          }

          final bloc = context.read<TrackerMapBloc>();
          final selectedPatient = state.selectedPatient;
          final topPadding = _cameraController.topBannerPadding(state);
          final canManageSelectedPatient =
              selectedPatient != null &&
              adminPatientIds.contains(selectedPatient.id);

          return Stack(
            children: [
              TrackerFlutterMap(
                initialTarget: initialTarget,
                state: state,
                topPadding: topPadding,
                focusedSafeZoneId: _focusedSafeZoneId,
                mapZoomNotifier: _mapZoomNotifier,
                onMapCreated: (controller) {
                  _cameraController.attachController(controller);
                  _cameraController.isMapReady = true;
                  final currentZoom = _cameraController.currentZoom;
                  final currentCenter = _cameraController.currentCenter;
                  _mapZoomNotifier.value = currentZoom;
                  _safeZoneRadiusNotifier.value =
                      SafeZoneCalculator.calculateRadiusInMeters(
                        latitude: currentCenter.latitude,
                        zoom: currentZoom,
                        circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
                      );
                  _cameraController.tryAutoCenter(
                    bloc.state,
                    initialPatientId: widget.initialPatientId,
                  );
                  final pendingId = _pendingNotificationFocusPatientId;
                  if (pendingId != null &&
                      bloc.state.status == TrackerMapStatus.loaded) {
                    _pendingNotificationFocusPatientId = null;
                    _cameraController.focusPatientIfReady(
                      bloc.state,
                      pendingId,
                    );
                  }
                },
                onPositionChanged: (center, zoom, bearing, hasGesture) {
                  _cameraController.updateCameraSnapshot(
                    center: center,
                    zoom: zoom,
                    bearing: bearing,
                  );
                  if (hasGesture) {
                    _cameraController.isCenteredOnFollower = false;
                    _cameraController.hasUserInteracted = true;
                  }
                  if (state.isEditingSafeZone) {
                    _safeZoneRadiusNotifier
                        .value = SafeZoneCalculator.calculateRadiusInMeters(
                      latitude: center.latitude,
                      zoom: zoom,
                      circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
                    );
                  }
                  _mapRotationNotifier.value = -bearing;
                  _mapZoomNotifier.value = zoom;
                },
                onTapEmptyMap: () {
                  if (!state.isEditingSafeZone &&
                      state.selectedPatientId != null) {
                    setState(() => _focusedSafeZoneId = null);
                    bloc.add(const PatientSelected(null));
                  }
                },
                onPatientMarkerTap: (patient) {
                  if (_focusedSafeZoneId != null) {
                    setState(() => _focusedSafeZoneId = null);
                  }
                  bloc.add(PatientSelected(patient.id));
                  _cameraController.focusOnPatientLocation(
                    patient,
                    topPadding: topPadding,
                  );
                },
              ),
              TrackerMapOverlays(
                state: state,
                bloc: bloc,
                cameraController: _cameraController,
                topPadding: topPadding,
                canManageSelectedPatient: canManageSelectedPatient,
                focusedSafeZoneId: _focusedSafeZoneId,
                savedAlertBannerPage: _savedAlertBannerPage,
                mapRotationNotifier: _mapRotationNotifier,
                safeZoneRadiusNotifier: _safeZoneRadiusNotifier,
                onFocusedSafeZoneChanged: (zoneId) =>
                    setState(() => _focusedSafeZoneId = zoneId),
                onAlertBannerPageChanged: (index) =>
                    _savedAlertBannerPage = index,
                onCenterWithoutLocation: _handleCenterWithoutLocation,
              ),
            ],
          );
        },
      ),
    );
  }
}
