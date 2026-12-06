import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/safe_zone_calculator.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../../location_tracking/data/services/location_permission_service.dart';
import '../../../notifications/domain/entities/notification_payload.dart';
import '../../../notifications/service/notification_service.dart';
import '../../domain/entities/patient_entity.dart';
import '../../domain/entities/safe_zone_entity.dart';
import '../bloc/tracker_map_bloc.dart';
import '../bloc/tracker_map_event.dart';
import '../bloc/tracker_map_state.dart';
import '../utils/initial_map_camera_resolver.dart';
import '../widgets/caregiver_location_permission_sheet.dart';
import '../widgets/expandable_patient_marker.dart';
import '../widgets/follower_location_marker.dart';
import '../widgets/patient_horizontal_list.dart';
import '../widgets/patient_quick_actions_bar.dart';
import '../widgets/safe_zone_setup_overlay.dart';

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
  final MapController _mapController = MapController();
  final LocationPermissionService _locationPermissionService =
      getIt<LocationPermissionService>();

  static const double _defaultFocusZoom =
      InitialMapCameraResolver.followerFocusZoom;
  static const double _maxAnimatedMoveDistanceMeters = 2500.0;

  late final NetworkTileProvider _tileProvider;
  late final TileLayer _tileLayer;
  AnimationController? _activeMoveController;

  InitialMapCameraTarget? _initialCameraTarget;
  bool _isMapReady = false;
  bool _hasAutoCentered = false;
  bool _hasUserInteracted = false;
  bool _hasShownInitialFailure = false;
  bool _isCenteredOnFollower = false;
  bool _isPatientOverviewMode = false;
  bool _hasPromptedLocation = false;
  String? _focusedSafeZoneId;
  String? _pendingNotificationFocusPatientId;
  StreamSubscription<NotificationPayload>? _notificationTapSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tileProvider = NetworkTileProvider(
      cachingProvider: BuiltInMapCachingProvider.getOrCreateInstance(
        overrideFreshAge: const Duration(days: 7),
        maxCacheSize: 100 * 1024 * 1024,
      ),
    );
    _tileLayer = TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.alzcare.mobile',
      tileProvider: _tileProvider,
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

  void _onNotificationTap(NotificationPayload payload) {
    if (!mounted) return;
    if (payload.actionType != NotificationActionType.safeZoneExit &&
        payload.actionType != NotificationActionType.emergencySos) {
      return;
    }
    final patientId = payload.patientId;
    if (patientId == null || patientId.isEmpty) return;

    _pendingNotificationFocusPatientId = patientId;
    _focusPatientIfReady(patientId);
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
      context.read<TrackerMapBloc>().add(
        PatientSelected(widget.initialPatientId),
      );
      _focusPatientIfReady(widget.initialPatientId!);
    }
  }

  void _focusPatientIfReady(String patientId) {
    if (!_isMapReady) return;
    final state = context.read<TrackerMapBloc>().state;
    final target = state.patients.cast<PatientEntity?>().firstWhere(
      (p) => p?.id == patientId,
      orElse: () => null,
    );
    if (target != null) {
      final hasMissingBanner = state.patients.any((p) => !p.hasSafeZones);
      _focusOnPatientLocation(target, hasMissingBanner: hasMissingBanner);
    }
  }

  void _focusOnPatientLocation(
    PatientEntity patient, {
    required bool hasMissingBanner,
  }) {
    if (!_isMapReady) return;
    _isCenteredOnFollower = false;

    if (patient.currentLocation != null) {
      _isPatientOverviewMode = false;
      final currentZoom = _mapController.camera.zoom;
      _animatedMapMove(
        patient.currentLocation!,
        currentZoom < 15.5 ? 15.5 : currentZoom,
      );
      return;
    }

    if (patient.hasSafeZones) {
      _focusOnPatientOverview(patient, hasMissingBanner: hasMissingBanner);
    }
  }

  void _focusOnPatientOverview(
    PatientEntity patient, {
    required bool hasMissingBanner,
  }) {
    if (!_isMapReady) return;
    _isCenteredOnFollower = false;

    if (patient.hasSafeZones) {
      _isPatientOverviewMode = true;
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
        padding: EdgeInsets.fromLTRB(
          36,
          hasMissingBanner ? 175 : 120,
          36,
          236,
        ),
        maxZoom: 16.5,
        minZoom: 3.0,
      ).fit(_mapController.camera);

      _animatedMapMove(fitted.center, fitted.zoom);
      return;
    }

    _focusOnPatientLocation(patient, hasMissingBanner: hasMissingBanner);
  }

  void _focusOnSafeZone(
    SafeZoneEntity zone, {
    required bool hasMissingBanner,
  }) {
    if (!_isMapReady) return;
    _isCenteredOnFollower = false;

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
      padding: EdgeInsets.fromLTRB(
        36,
        hasMissingBanner ? 175 : 120,
        36,
        236,
      ),
      maxZoom: 16.5,
      minZoom: 3.0,
    ).fit(_mapController.camera);

    _animatedMapMove(fitted.center, fitted.zoom);
  }

  void _tryAutoCenter(TrackerMapState state) {
    if (_hasAutoCentered ||
        !_isMapReady ||
        _hasUserInteracted ||
        state.isEditingSafeZone) {
      return;
    }

    final allowFollower =
        state.status == TrackerMapStatus.loaded ||
        state.status == TrackerMapStatus.failure;
    final target = InitialMapCameraResolver.resolve(
      mapState: state,
      initialPatientId: widget.initialPatientId,
      allowFallback: allowFollower,
    );
    if (target == null || target.isFallback) return;

    if (_initialCameraTarget?.source ==
            InitialCameraSource.dashboardSummaryLocation &&
        target.bounds == null) {
      final deltaMeters = const Distance().as(
        LengthUnit.Meter,
        _mapController.camera.center,
        target.center,
      );
      if (deltaMeters < 50.0) {
        _hasAutoCentered = true;
        return;
      }
    }

    _hasAutoCentered = true;
    _isPatientOverviewMode =
        target.source == InitialCameraSource.selectedPatientSafeZones ||
        target.source == InitialCameraSource.patientSafeZones;

    if (target.bounds != null) {
      final hasMissingBanner = state.patients.any((p) => !p.hasSafeZones);
      final fitted = CameraFit.bounds(
        bounds: target.bounds!,
        padding: EdgeInsets.fromLTRB(
          36,
          hasMissingBanner ? 175 : 120,
          36,
          state.selectedPatient != null ? 236 : 96,
        ),
        maxZoom: 16.5,
        minZoom: 3.0,
      ).fit(_mapController.camera);
      _animatedMapMove(fitted.center, fitted.zoom);
    } else {
      _animatedMapMove(target.center, target.zoom);
    }
  }

  void _cancelActiveMoveAnimation() {
    final active = _activeMoveController;
    if (active != null) {
      _activeMoveController = null;
      active.stop();
      active.dispose();
    }
  }

  /// Haritayı animasyonlu olarak belirli bir konuma, zoom'a ve açıya taşır
  void _animatedMapMove(
    LatLng destLocation,
    double destZoom, {
    double? destRotation,
  }) {
    _cancelActiveMoveAnimation();

    final camera = _mapController.camera;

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
      _mapController.moveAndRotate(destLocation, destZoom, targetRotation);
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
      vsync: this,
    );
    _activeMoveController = controller;

    final Animation<double> animation = CurvedAnimation(
      parent: controller,
      curve: Curves.fastOutSlowIn,
    );

    controller.addListener(() {
      if (!mounted || _activeMoveController != controller) return;
      _mapController.moveAndRotate(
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

  /// ÜSTTEKİ BUTON: Nerede olursa olsun haritayı Kuzey'e (0.0 dereceye) döndürür
  void _resetNorth() {
    _animatedMapMove(
      _mapController.camera.center,
      _mapController.camera.zoom,
      destRotation: 0.0,
    );
  }

  /// ALTTAKİ ANA FAB: İlk basışta mevcut zoom'u koruyarak merkeze alır,
  /// ikinci basışta (zaten merkezdeyken) yakınlaştırır.
  void _centerOnFollower(LatLng? followerLocation) {
    if (followerLocation == null || !_isMapReady) return;

    final camera = _mapController.camera;
    final centerPx = camera.projectAtZoom(camera.center);
    final followerPx = camera.projectAtZoom(followerLocation);
    final isAlreadyCentered = (centerPx - followerPx).distance <= 12.0;

    if (!_isCenteredOnFollower && !isAlreadyCentered) {
      _isCenteredOnFollower = true;
      _animatedMapMove(followerLocation, camera.zoom);
    } else {
      _isCenteredOnFollower = true;
      final targetZoom = camera.zoom < 16.0 ? 16.0 : camera.zoom;
      _animatedMapMove(followerLocation, targetZoom);
    }
  }

  // Sadece pusula dönüşünü, zoom seviyesini ve Safe-Zone yarıçapını dinleyecek izleyiciler
  final ValueNotifier<double> _mapRotationNotifier = ValueNotifier(0.0);
  final ValueNotifier<double> _mapZoomNotifier = ValueNotifier(
    InitialMapCameraResolver.followerFocusZoom,
  );
  final ValueNotifier<double> _safeZoneRadiusNotifier = ValueNotifier(0.0);

  @override
  void dispose() {
    _cancelActiveMoveAnimation();
    if (_initialCameraTarget == null) {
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
        final ids = patients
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

  InitialMapCameraTarget? _resolveOrLatchInitialTarget(
    TrackerMapState state,
    LatLng? dashboardHint,
  ) {
    if (_initialCameraTarget != null) {
      return _initialCameraTarget;
    }

    final allowFallback =
        state.status == TrackerMapStatus.loaded ||
        state.status == TrackerMapStatus.failure;
    final resolved = InitialMapCameraResolver.resolve(
      mapState: state,
      initialPatientId: widget.initialPatientId,
      dashboardHintLocation: dashboardHint,
      allowFallback: allowFallback,
    );
    if (resolved == null) return null;

    _initialCameraTarget = resolved;
    _mapZoomNotifier.value = resolved.zoom;
    _isCenteredOnFollower =
        resolved.source == InitialCameraSource.followerLocation;
    _hasAutoCentered =
        !resolved.isFallback &&
        resolved.source != InitialCameraSource.dashboardSummaryLocation;
    _isPatientOverviewMode =
        resolved.source == InitialCameraSource.selectedPatientSafeZones ||
        resolved.source == InitialCameraSource.patientSafeZones;
    return resolved;
  }

  Widget _buildInitialLoadingView(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colorScheme.surfaceContainerLowest,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Harita hazırlanıyor...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminPatientIdsKey = _watchAdminPatientIdsKey(context);
    final adminPatientIds = adminPatientIdsKey.isEmpty
        ? const <String>{}
        : adminPatientIdsKey.split(',').toSet();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Takipçi Haritası'),
      ),
      body: BlocConsumer<TrackerMapBloc, TrackerMapState>(
        listener: (context, state) {
          if (state.status == TrackerMapStatus.loaded) {
            _hasShownInitialFailure = false;
            _tryAutoCenter(state);
            final pendingId = _pendingNotificationFocusPatientId;
            if (pendingId != null && _isMapReady) {
              _pendingNotificationFocusPatientId = null;
              _focusPatientIfReady(pendingId);
            }
          } else if (state.followerLocation != null) {
            _tryAutoCenter(state);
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
        },
        builder: (context, state) {
          final initialTarget = _resolveOrLatchInitialTarget(
            state,
            _readDashboardHintLocation(context),
          );
          if (initialTarget == null) {
            return _buildInitialLoadingView(context);
          }

          final bloc = context.read<TrackerMapBloc>();
          final selectedPatient = state.selectedPatient;
          final hasMissingBanner = state.patients.any((p) => !p.hasSafeZones);
          final canManageSelectedPatient =
              selectedPatient != null &&
              adminPatientIds.contains(selectedPatient.id);

          return Stack(
            children: [
              // 1. ANA HARİTA KATMANI
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerLow,
                  initialCenter: initialTarget.center,
                  initialZoom: initialTarget.zoom,
                  initialCameraFit: initialTarget.bounds != null
                      ? CameraFit.bounds(
                          bounds: initialTarget.bounds!,
                          padding: EdgeInsets.fromLTRB(
                            36,
                            hasMissingBanner ? 175 : 120,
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
                  onPositionChanged: (camera, hasGesture) {
                    if (hasGesture) {
                      _cancelActiveMoveAnimation();
                      _isCenteredOnFollower = false;
                      _hasUserInteracted = true;
                    }

                    // Eğer Safe-Zone düzenleme modundaysak, çemberin yarıçapını güncelle
                    if (state.isEditingSafeZone) {
                      _safeZoneRadiusNotifier
                          .value = SafeZoneCalculator.calculateRadiusInMeters(
                        latitude: camera.center.latitude,
                        zoom: camera.zoom,
                        circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
                      );
                    }

                    // AÇIYI VE ZOOM SEVİYESİNİ GÜNCELLE
                    _mapRotationNotifier.value = camera.rotation;
                    _mapZoomNotifier.value = camera.zoom;
                  },
                  onTap: (_, _) {
                    // Haritanın boş bir yerine tıklanırsa seçimi kaldır (marker küçülür)
                    if (!state.isEditingSafeZone &&
                        state.selectedPatientId != null) {
                      setState(() => _focusedSafeZoneId = null);
                      _isPatientOverviewMode = false;
                      bloc.add(const PatientSelected(null));
                    }
                  },
                  onMapReady: () {
                    _isMapReady = true;
                    _mapZoomNotifier.value = _mapController.camera.zoom;
                    _safeZoneRadiusNotifier
                        .value = SafeZoneCalculator.calculateRadiusInMeters(
                      latitude: _mapController.camera.center.latitude,
                      zoom: _mapController.camera.zoom,
                      circleRadiusInPixels: SafeZoneSetupOverlay.circleRadius,
                    );
                    _tryAutoCenter(bloc.state);
                    final pendingId = _pendingNotificationFocusPatientId;
                    if (pendingId != null &&
                        bloc.state.status == TrackerMapStatus.loaded) {
                      _pendingNotificationFocusPatientId = null;
                      _focusPatientIfReady(pendingId);
                    }
                  },
                  onMapEvent: (event) {
                    _mapRotationNotifier.value = _mapController.camera.rotation;
                  },
                ),
                children: [
                  _tileLayer,

                  // 2. KAYITLI SAFE-ZONE ÇEMBERLERİ KATMANI
                  CircleLayer(
                    circles: state.patients.expand((patient) {
                      if (!patient.hasSafeZones) return const <CircleMarker>[];

                      final shouldShowAllForPatient =
                          patient.isOutOfSafeZone ||
                          patient.id == state.selectedPatientId;
                      if (!shouldShowAllForPatient) {
                        return const <CircleMarker>[];
                      }

                      final isOut = patient.isOutOfSafeZone;
                      final editingId = state.editingSafeZone?.id;
                      final isSelectedPatient =
                          patient.id == state.selectedPatientId;
                      final hasFocusedZone =
                          isSelectedPatient &&
                          !state.isEditingSafeZone &&
                          _focusedSafeZoneId != null &&
                          patient.safeZones.any(
                            (z) => z.id == _focusedSafeZoneId,
                          );

                      return patient.safeZones
                          .where((zone) {
                            // Düzenlenmekte olan çemberi gizle (ekran ortasındaki mor çember ile çakışmasın)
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
                                hasFocusedZone && zone.id == _focusedSafeZoneId;
                            final double fillAlpha;
                            final double strokeWidth;
                            if (hasFocusedZone) {
                              fillAlpha = isFocusedZone
                                  ? (isOut ? 0.26 : 0.24)
                                  : 0.08;
                              strokeWidth = isFocusedZone ? 3.5 : 1.5;
                            } else {
                              fillAlpha = isOut ? 0.22 : 0.18;
                              strokeWidth = 2.5;
                            }

                            return CircleMarker(
                              point: zone.center,
                              radius: zone.radiusInMeters,
                              useRadiusInMeter: true,
                              color: isOut
                                  ? Theme.of(context).appColors.danger
                                        .withValues(alpha: fillAlpha)
                                  : Theme.of(context).appColors.success
                                        .withValues(alpha: fillAlpha),
                              borderColor: isOut
                                  ? Theme.of(context).appColors.danger
                                  : Theme.of(context).appColors.success,
                              borderStrokeWidth: strokeWidth,
                            );
                          });
                    }).toList(),
                  ),

                  // 3. MARKER KATMANI (Takipçi + Hastalar)
                  MarkerLayer(
                    rotate: true,
                    markers: [
                      // Takipçinin Kendi Konumu (Mavi Nokta + Yön Oku)
                      if (state.followerLocation != null)
                        Marker(
                          point: state.followerLocation!,
                          width: 64,
                          height: 64,
                          rotate: false,
                          child: const FollowerLocationMarker(),
                        ),

                      // Hasta Marker'ları (Konumu olan hastalar için)
                      ...state.patients
                          .where((patient) => patient.currentLocation != null)
                          .map((patient) {
                            final isSelected =
                                patient.id == state.selectedPatientId &&
                                !state.isEditingSafeZone;
                            final hasMissingBanner = state.patients.any(
                              (p) => !p.hasSafeZones,
                            );

                            return Marker(
                              point: patient.currentLocation!,
                              width: ExpandablePatientMarker.markerWidth(
                                patient,
                              ),
                              height: ExpandablePatientMarker.markerHeight(
                                patient,
                              ),
                              alignment: Alignment.topCenter,
                              rotate: true,
                              child: ValueListenableBuilder<double>(
                                valueListenable: _mapZoomNotifier,
                                builder: (context, zoom, _) {
                                  final markerScale =
                                      0.6 +
                                      0.4 *
                                          ((zoom - 9.0) / 6.0).clamp(0.0, 1.0);
                                  return ExpandablePatientMarker(
                                    patient: patient,
                                    isSelected: isSelected,
                                    scale: markerScale,
                                    onTap: () {
                                      if (_focusedSafeZoneId != null) {
                                        setState(
                                          () => _focusedSafeZoneId = null,
                                        );
                                      }
                                      bloc.add(PatientSelected(patient.id));
                                      _focusOnPatientLocation(
                                        patient,
                                        hasMissingBanner: hasMissingBanner,
                                      );
                                    },
                                  );
                                },
                              ),
                            );
                          }),
                    ],
                  ),
                ],
              ),

              if (state.status == TrackerMapStatus.loading &&
                  state.patients.isEmpty)
                const Positioned(
                  top: 16,
                  right: 16,
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),

              // 4. ÜST YATAY HASTA LİSTESİ
              if (!state.isEditingSafeZone && state.patients.isNotEmpty)
                Positioned(
                  top: 8,
                  left: 0,
                  right: 0,
                  child: PatientHorizontalList(
                    patients: state.patients,
                    selectedPatientId: state.selectedPatientId,
                    onPatientTap: (patient) {
                      final isAlreadySelected =
                          state.selectedPatientId == patient.id;
                      final wasFocusedOnSafeZone = _focusedSafeZoneId != null;
                      if (wasFocusedOnSafeZone) {
                        setState(() => _focusedSafeZoneId = null);
                      }
                      if (!isAlreadySelected) {
                        bloc.add(PatientSelected(patient.id));
                      }
                      if (patient.currentLocation != null ||
                          patient.hasSafeZones) {
                        final hasMissingBanner = state.patients.any(
                          (p) => !p.hasSafeZones,
                        );
                        final canToggleOverview =
                            isAlreadySelected &&
                            !wasFocusedOnSafeZone &&
                            patient.hasSafeZones &&
                            patient.currentLocation != null;

                        if (canToggleOverview) {
                          if (_isPatientOverviewMode) {
                            _focusOnPatientLocation(
                              patient,
                              hasMissingBanner: hasMissingBanner,
                            );
                          } else {
                            _focusOnPatientOverview(
                              patient,
                              hasMissingBanner: hasMissingBanner,
                            );
                          }
                        } else {
                          _focusOnPatientLocation(
                            patient,
                            hasMissingBanner: hasMissingBanner,
                          );
                        }
                      } else {
                        _isPatientOverviewMode = false;
                        AppSnackBar.showInfo(
                          context,
                          '${patient.name} henüz konum göndermedi.',
                        );
                      }
                    },
                  ),
                ),

              // 4.5. GÜVENLİ BÖLGESİ OLMAYAN HASTALAR İÇİN UYARI (Floating Alert)
              if (!state.isEditingSafeZone)
                Builder(
                  builder: (context) {
                    final missingSafeZonePatients = state.patients
                        .where((p) => !p.hasSafeZones)
                        .toList();

                    if (missingSafeZonePatients.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    final isSingle = missingSafeZonePatients.length == 1;
                    final text = isSingle
                        ? '${missingSafeZonePatients.first.name} için güvenli bölge tanımlanmamış.'
                        : '${missingSafeZonePatients.length} hastanız için güvenli bölge eksik.';

                    return Positioned(
                      top: 115, // Yatay listenin (100px) hemen altına hizalanır
                      left: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .appColors
                              .warningContainer
                              .withValues(alpha: 0.95),
                          borderRadius: AppRadius.md,
                          border: Border.all(
                            color: Theme.of(context).appColors.warningBorder,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).appColors.softShadow,
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Theme.of(context).appColors.warning,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                text,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(
                                        context,
                                      ).appColors.onWarningContainer,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

              // 5. ALT BİLGİ VE AKSİYON KARTI (Hasta seçiliyse görünür)
              if (selectedPatient != null && !state.isEditingSafeZone)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: PatientQuickActionsBar(
                    selectedPatient: selectedPatient,
                    focusedSafeZoneId:
                        selectedPatient.safeZones.any(
                          (z) => z.id == _focusedSafeZoneId,
                        )
                        ? _focusedSafeZoneId
                        : null,
                    canManageSafeZones: canManageSelectedPatient,
                    onClose: () {
                      setState(() => _focusedSafeZoneId = null);
                      _isPatientOverviewMode = false;
                      bloc.add(const PatientSelected(null));
                    },
                    onAddSafeZone: () {
                      if (!canManageSelectedPatient) return;
                      setState(() => _focusedSafeZoneId = null);
                      final target =
                          selectedPatient.currentLocation ??
                          (selectedPatient.hasSafeZones
                              ? selectedPatient.safeZones.last.center
                              : null) ??
                          state.followerLocation;
                      if (target != null) {
                        _animatedMapMove(target, _defaultFocusZoom);
                      }
                      bloc.add(const SafeZoneEditModeToggled(true));
                    },
                    onFocusSafeZone: (zone) {
                      final hasMissingBanner = state.patients.any(
                        (p) => !p.hasSafeZones,
                      );
                      if (_focusedSafeZoneId == zone.id) {
                        setState(() => _focusedSafeZoneId = null);
                        if (_isPatientOverviewMode) {
                          _focusOnPatientOverview(
                            selectedPatient,
                            hasMissingBanner: hasMissingBanner,
                          );
                        } else {
                          _focusOnPatientLocation(
                            selectedPatient,
                            hasMissingBanner: hasMissingBanner,
                          );
                        }
                      } else {
                        setState(() => _focusedSafeZoneId = zone.id);
                        _focusOnSafeZone(
                          zone,
                          hasMissingBanner: hasMissingBanner,
                        );
                      }
                    },
                    onEditSafeZone: (zone) {
                      if (!canManageSelectedPatient) return;
                      setState(() => _focusedSafeZoneId = null);
                      final targetZoom =
                          SafeZoneCalculator.calculateZoomForRadius(
                            latitude: zone.center.latitude,
                            radiusInMeters: zone.radiusInMeters,
                            circleRadiusInPixels:
                                SafeZoneSetupOverlay.circleRadius,
                          );
                      _animatedMapMove(zone.center, targetZoom);
                      bloc.add(
                        SafeZoneEditModeToggled(true, editingZone: zone),
                      );
                    },
                  ),
                ),

              // 6. SAĞ ALT BUTON GRUBU: ÜSTTE KUZEY (NORTH) BUTONU + ALTTA KONUMUM (FAB)
              if (!state.isEditingSafeZone)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 250),
                  right: 16,
                  bottom: selectedPatient == null
                      ? 24
                      : (selectedPatient.hasSafeZones ? 216 : 172),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ÜSTTEKİ KUZEYE DÖNDÜRME (NORTH) BUTONU
                      ValueListenableBuilder<double>(
                        valueListenable: _mapRotationNotifier,
                        builder: (context, rotation, child) {
                          // Açı -1 ile 1 derece arasındaysa sıfır kabul et ve gizle
                          final normalized = rotation % 360;
                          final isRotated =
                              normalized.abs() > 1.0 &&
                              (normalized.abs() - 360).abs() > 1.0;

                          return AnimatedScale(
                            scale: isRotated ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 200),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: FloatingActionButton.small(
                                heroTag: 'reset_north_fab',
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.surface,
                                foregroundColor: Theme.of(
                                  context,
                                ).appColors.danger,
                                tooltip: 'Kuzeye Döndür',
                                onPressed: _resetNorth,
                                child: Transform.rotate(
                                  // Canlı rotasyon değerini kullan
                                  angle: rotation * (3.1415926535 / 180.0),
                                  child: const Icon(Icons.explore),
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      // ALTTAKİ KONUMUMA ODAKLAN (FAB) BUTONU
                      FloatingActionButton(
                        heroTag: 'center_my_location_fab',
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        foregroundColor: Theme.of(context).appColors.info,
                        tooltip: 'Konumuma Odaklan',
                        onPressed: () {
                          if (state.followerLocation != null) {
                            _centerOnFollower(state.followerLocation);
                          } else {
                            _handleCenterWithoutLocation();
                          }
                        },
                        child: const Icon(Icons.my_location),
                      ),
                    ],
                  ),
                ),

              // 6.5. KONUM YOKSA FALLBACK BİLGİ KARTI
              if (state.status == TrackerMapStatus.loaded &&
                  !state.isEditingSafeZone &&
                  selectedPatient == null &&
                  !InitialMapCameraResolver.hasAnyRealTarget(state))
                Positioned(
                  left: 16,
                  right: 88,
                  bottom: 24,
                  child: Material(
                    color: Theme.of(
                      context,
                    ).colorScheme.surface.withValues(alpha: 0.95),
                    elevation: 3,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _handleCenterWithoutLocation,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_off_outlined,
                              size: 20,
                              color: Theme.of(context).appColors.warning,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Henüz konum bilgisi yok. Kendi konumunuzu görmek için dokunun.',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // 7. SAFE-ZONE AYARLAMA OVERLAY KATMANI
              if (state.isEditingSafeZone &&
                  selectedPatient != null &&
                  canManageSelectedPatient)
                ValueListenableBuilder<double>(
                  valueListenable: _safeZoneRadiusNotifier,
                  builder: (context, radius, child) {
                    return SafeZoneSetupOverlay(
                      patientName: selectedPatient.name,
                      initialName:
                          state.editingSafeZone?.name ??
                          (selectedPatient.hasSafeZones ? '' : 'Ev'),
                      currentRadiusInMeters: radius,
                      hasExistingSafeZone: state.editingSafeZone != null,
                      onCancel: () =>
                          bloc.add(const SafeZoneEditModeToggled(false)),
                      onRemove: () => bloc.add(
                        SafeZoneRemoved(safeZoneId: state.editingSafeZone?.id),
                      ),
                      onSave: (name) => bloc.add(
                        SafeZoneSaved(
                          name: name,
                          center: _mapController.camera.center,
                          radiusInMeters: radius,
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
