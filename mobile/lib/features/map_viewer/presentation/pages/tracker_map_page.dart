import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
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
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final LocationPermissionService _locationPermissionService =
      getIt<LocationPermissionService>();

  late final TrackerMapCameraController _cameraController;
  late final NetworkTileProvider _tileProvider;
  late final TileLayer _tileLayer;

  final ValueNotifier<double> _mapRotationNotifier = ValueNotifier(0.0);
  final ValueNotifier<double> _mapZoomNotifier = ValueNotifier(
    InitialMapCameraResolver.followerFocusZoom,
  );
  final ValueNotifier<double> _safeZoneRadiusNotifier = ValueNotifier(0.0);

  bool _hasShownInitialFailure = false;
  bool _hasPromptedLocation = false;
  String? _focusedSafeZoneId;
  String? _pendingNotificationFocusPatientId;
  int _savedAlertBannerPage = 0;
  StreamSubscription<NotificationPayload>? _notificationTapSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cameraController = TrackerMapCameraController(
      vsync: this,
      isMounted: () => mounted,
    );
    _tileProvider = NetworkTileProvider(
      cachingProvider: BuiltInMapCachingProvider.getOrCreateInstance(
        overrideFreshAge: const Duration(days: 7),
        maxCacheSize: 100 * 1024 * 1024,
      ),
    );
    _tileLayer = _createTileLayer(_tileProvider);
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

  TileLayer _createTileLayer(NetworkTileProvider tileProvider) {
    return TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.alzcare.mobile',
      tileProvider: tileProvider,
      keepBuffer: 3,
      panBuffer: 1,
      // Note: TileDisplay.instantaneous() triggers synchronous _pruneWithCurrentCamera()
      // in flutter_map 8.3.2 before the next frame updates MapCamera.of(context),
      // which prunes RAM-cached destination tiles on long-distance moveAndRotate jumps.
      // Using fadeIn with startOpacity: 0.99 (must be < 1.0 so AnimationController advances)
      // keeps tiles visually instant while deferring pruning past the frame rebuild.
      tileDisplay: const TileDisplay.fadeIn(
        duration: Duration(milliseconds: 60),
        startOpacity: 0.99,
        reloadStartOpacity: 0.99,
      ),
      tileUpdateTransformer: TileUpdateTransformers.throttle(
        const Duration(milliseconds: 100),
      ),
      evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
    );
  }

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

    _pendingNotificationFocusPatientId = patientId;
    _cameraController.focusPatientIfReady(
      context.read<TrackerMapBloc>().state,
      patientId,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkFollowerLocationPermission(promptIfDenied: false);
    }
  }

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
    if (_cameraController.initialCameraTarget == null) {
      unawaited(_tileProvider.dispose());
    }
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

  void _onBlocStateChanged(BuildContext context, TrackerMapState state) {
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
                mapController: _cameraController.mapController,
                tileLayer: _tileLayer,
                initialTarget: initialTarget,
                state: state,
                topPadding: topPadding,
                focusedSafeZoneId: _focusedSafeZoneId,
                mapZoomNotifier: _mapZoomNotifier,
                onPositionChanged: (camera, hasGesture) {
                  if (hasGesture) {
                    _cameraController.cancelActiveMoveAnimation();
                    _cameraController.isCenteredOnFollower = false;
                    _cameraController.hasUserInteracted = true;
                  }
                  if (state.isEditingSafeZone) {
                    _safeZoneRadiusNotifier
                        .value = SafeZoneCalculator.calculateRadiusInMeters(
                      latitude: camera.center.latitude,
                      zoom: camera.zoom,
                      circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
                    );
                  }
                  _mapRotationNotifier.value = camera.rotation;
                  _mapZoomNotifier.value = camera.zoom;
                },
                onTapEmptyMap: () {
                  if (!state.isEditingSafeZone &&
                      state.selectedPatientId != null) {
                    setState(() => _focusedSafeZoneId = null);
                    _cameraController.isPatientOverviewMode = false;
                    bloc.add(const PatientSelected(null));
                  }
                },
                onMapReady: () {
                  final mapCamera = _cameraController.mapController.camera;
                  _cameraController.isMapReady = true;
                  _mapZoomNotifier.value = mapCamera.zoom;
                  _safeZoneRadiusNotifier.value =
                      SafeZoneCalculator.calculateRadiusInMeters(
                        latitude: mapCamera.center.latitude,
                        zoom: mapCamera.zoom,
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
                onMapRotationChanged: (rotation) {
                  _mapRotationNotifier.value = rotation;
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
