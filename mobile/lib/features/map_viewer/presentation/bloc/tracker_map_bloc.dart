import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/core/errors/error_handler.dart';

import '../../../care_network/domain/repositories/care_network_repository.dart';
import '../../domain/entities/patient_entity.dart';
import '../../domain/entities/safe_zone_entity.dart';
import '../../domain/usecases/disconnect_tracking_usecase.dart';
import '../../domain/usecases/get_follower_location_stream_usecase.dart';
import '../../domain/usecases/load_tracked_patients_usecase.dart';
import '../../domain/usecases/remove_safe_zone_usecase.dart';
import '../../domain/usecases/set_safe_zone_usecase.dart';
import '../../domain/usecases/watch_tracked_patients_usecase.dart';
import 'tracker_map_event.dart';
import 'tracker_map_state.dart';

/// Takipçi haritasının durumunu, REST ilk yüklemesini, SignalR canlı hasta
/// konum akışını, güvenli bölge düzenleme işlemlerini ve takipçinin kendi GPS
/// konumunu yöneten BLoC'tur.
@injectable
class TrackerMapBloc extends Bloc<TrackerMapEvent, TrackerMapState> {
  final WatchTrackedPatientsUseCase _watchTrackedPatientsUseCase;
  final LoadTrackedPatientsUseCase _loadTrackedPatientsUseCase;
  final DisconnectTrackingUseCase _disconnectTrackingUseCase;
  final SetSafeZoneUseCase _setSafeZoneUseCase;
  final RemoveSafeZoneUseCase _removeSafeZoneUseCase;
  final GetFollowerLocationStreamUseCase _getFollowerLocationStreamUseCase;
  final CareNetworkRepository _careNetworkRepository;

  bool _streamsStarted = false;
  StreamSubscription<LatLng>? _followerLocationSubscription;
  Timer? _followerResolutionTimer;
  StreamSubscription<void>? _networkSubscription;

  TrackerMapBloc(
    this._watchTrackedPatientsUseCase,
    this._loadTrackedPatientsUseCase,
    this._disconnectTrackingUseCase,
    this._setSafeZoneUseCase,
    this._removeSafeZoneUseCase,
    this._getFollowerLocationStreamUseCase,
    this._careNetworkRepository,
  ) : super(const TrackerMapState()) {
    on<TrackerMapStarted>(_onStarted);
    on<TrackerMapRefreshRequested>(_onRefreshRequested);
    on<PatientSelected>(_onPatientSelected);
    on<SafeZoneEditModeToggled>(_onSafeZoneEditModeToggled);
    on<SafeZoneSaved>(_onSafeZoneSaved);
    on<SafeZoneRemoved>(_onSafeZoneRemoved);
    on<TrackerMapErrorCleared>(_onErrorCleared);
    on<FollowerLocationTrackingRequested>(_onFollowerLocationTrackingRequested);
    on<FollowerLocationTrackingStopped>(_onFollowerLocationTrackingStopped);
    on<_FollowerLocationUpdated>(_onFollowerLocationUpdated);
    on<_FollowerLocationStreamClosed>(_onFollowerLocationStreamClosed);
    on<_FollowerLocationResolutionTimedOut>(
      _onFollowerLocationResolutionTimedOut,
    );

    _networkSubscription = _careNetworkRepository.onNetworkChanged.listen((_) {
      if (!isClosed && _streamsStarted) {
        add(const TrackerMapRefreshRequested());
      }
    });
  }

  /// Ekran kapandığında tüm abonelikleri iptal eder ve SignalR bağlantısını
  /// önbelleği temizleyerek sonlandırır.
  @override
  Future<void> close() {
    _networkSubscription?.cancel();
    _followerLocationSubscription?.cancel();
    _followerLocationSubscription = null;
    _followerResolutionTimer?.cancel();
    _followerResolutionTimer = null;
    unawaited(_disconnectTrackingUseCase(clearCache: true));
    return super.close();
  }

  /// Harita ilk açıldığında takipçi GPS akışını başlatır, REST ile son
  /// konumları yükler ve SignalR üzerinden gelen canlı hasta listesini dinler.
  Future<void> _onStarted(
    TrackerMapStarted event,
    Emitter<TrackerMapState> emit,
  ) async {
    if (_streamsStarted) {
      _startFollowerLocationTracking(emit);
      await _loadPatients(emit, selectPatientId: event.initialPatientId);
      return;
    }

    _streamsStarted = true;
    emit(
      state.copyWith(
        status: TrackerMapStatus.loading,
        selectedPatientId: event.initialPatientId,
        clearErrorMessage: true,
      ),
    );

    _startFollowerLocationTracking(emit);
    await _loadPatients(emit, selectPatientId: event.initialPatientId);
    await emit.forEach<List<PatientEntity>>(
      _watchTrackedPatientsUseCase(),
      onData: (patients) {
        var nextState = state.copyWith(
          status: TrackerMapStatus.loaded,
          patients: patients,
        );
        final editingId = state.editingSafeZone?.id;
        if (state.isEditingSafeZone &&
            editingId != null &&
            editingId.isNotEmpty) {
          final selected = nextState.selectedPatient;
          final stillExists =
              selected?.safeZones.any((z) => z.id == editingId) ?? false;
          if (!stillExists) {
            nextState = nextState.copyWith(
              isEditingSafeZone: false,
              clearEditingSafeZone: true,
            );
          }
        }
        return nextState;
      },
      onError: (error, _) => state.copyWith(
        status: TrackerMapStatus.failure,
        errorMessage: ErrorHandler.getMessage(error),
      ),
    );
  }

  void _onFollowerLocationTrackingRequested(
    FollowerLocationTrackingRequested event,
    Emitter<TrackerMapState> emit,
  ) {
    _startFollowerLocationTracking(emit);
  }

  Future<void> _onFollowerLocationTrackingStopped(
    FollowerLocationTrackingStopped event,
    Emitter<TrackerMapState> emit,
  ) async {
    await _followerLocationSubscription?.cancel();
    _followerLocationSubscription = null;
    _followerResolutionTimer?.cancel();
    _followerResolutionTimer = null;
  }

  void _onFollowerLocationUpdated(
    _FollowerLocationUpdated event,
    Emitter<TrackerMapState> emit,
  ) {
    _followerResolutionTimer?.cancel();
    _followerResolutionTimer = null;
    emit(
      state.copyWith(
        followerLocation: event.location,
        followerLocationStatus: FollowerLocationStatus.available,
      ),
    );
  }

  void _onFollowerLocationStreamClosed(
    _FollowerLocationStreamClosed event,
    Emitter<TrackerMapState> emit,
  ) {
    _followerResolutionTimer?.cancel();
    _followerResolutionTimer = null;
    _followerLocationSubscription = null;
    if (state.followerLocation == null) {
      emit(
        state.copyWith(
          followerLocationStatus: FollowerLocationStatus.unavailable,
        ),
      );
    }
  }

  void _onFollowerLocationResolutionTimedOut(
    _FollowerLocationResolutionTimedOut event,
    Emitter<TrackerMapState> emit,
  ) {
    if (state.followerLocation == null &&
        state.followerLocationStatus == FollowerLocationStatus.resolving) {
      emit(
        state.copyWith(
          followerLocationStatus: FollowerLocationStatus.unavailable,
        ),
      );
    }
  }

  /// Takipçinin kendi konum akışını başlatır; 3 saniye içinde ilk konum
  /// gelmezse durumu `unavailable` yaparak harita açılışını bloklamaz.
  void _startFollowerLocationTracking(Emitter<TrackerMapState> emit) {
    if (_followerLocationSubscription != null) return;
    _followerResolutionTimer?.cancel();

    if (state.followerLocation == null) {
      emit(
        state.copyWith(followerLocationStatus: FollowerLocationStatus.resolving),
      );
      // GPS yavaşsa başlangıç kamerası çözümleyicisinin sonsuza dek beklemesini önle.
      _followerResolutionTimer = Timer(const Duration(seconds: 3), () {
        if (!isClosed &&
            state.followerLocation == null &&
            state.followerLocationStatus == FollowerLocationStatus.resolving) {
          add(const _FollowerLocationResolutionTimedOut());
        }
      });
    }

    _followerLocationSubscription = _getFollowerLocationStreamUseCase().listen(
      (location) {
        if (!isClosed) {
          add(_FollowerLocationUpdated(location));
        }
      },
      onDone: () {
        if (!isClosed) {
          add(const _FollowerLocationStreamClosed());
        }
      },
      onError: (_) {
        if (!isClosed) {
          add(const _FollowerLocationStreamClosed());
        }
      },
    );
  }

  Future<void> _onRefreshRequested(
    TrackerMapRefreshRequested event,
    Emitter<TrackerMapState> emit,
  ) async {
    await _loadPatients(emit, selectPatientId: event.selectPatientId);
  }

  /// REST üzerinden takip edilen hastaların son konumlarını yükler ve SignalR
  /// bağlantısını kurar.
  Future<void> _loadPatients(
    Emitter<TrackerMapState> emit, {
    String? selectPatientId,
  }) async {
    final result = await _loadTrackedPatientsUseCase();
    result.fold(
      (failure) {
        if (state.patients.isEmpty) {
          emit(
            state.copyWith(
              status: TrackerMapStatus.failure,
              errorMessage: failure.message,
            ),
          );
        } else {
          emit(state.copyWith(actionErrorMessage: failure.message));
        }
      },
      (patients) {
        emit(
          state.copyWith(
            status: TrackerMapStatus.loaded,
            patients: patients,
            selectedPatientId: selectPatientId ?? state.selectedPatientId,
            clearErrorMessage: true,
          ),
        );
      },
    );
  }

  void _onPatientSelected(
    PatientSelected event,
    Emitter<TrackerMapState> emit,
  ) {
    if (event.patientId == null) {
      emit(
        state.copyWith(
          clearSelectedPatient: true,
          isEditingSafeZone: false,
          clearEditingSafeZone: true,
        ),
      );
    } else {
      final isSamePatient = state.selectedPatientId == event.patientId;
      emit(
        state.copyWith(
          selectedPatientId: event.patientId,
          isEditingSafeZone: isSamePatient ? state.isEditingSafeZone : false,
          clearEditingSafeZone: !isSamePatient,
        ),
      );
    }
  }

  void _onSafeZoneEditModeToggled(
    SafeZoneEditModeToggled event,
    Emitter<TrackerMapState> emit,
  ) {
    if (state.selectedPatientId == null) return;
    if (!event.isEditing) {
      emit(
        state.copyWith(
          isEditingSafeZone: false,
          clearEditingSafeZone: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          isEditingSafeZone: true,
          editingSafeZone: event.editingZone,
          clearEditingSafeZone: event.editingZone == null,
        ),
      );
    }
  }

  /// Seçili hasta için yeni bir güvenli bölge ekler veya mevcut bölgeyi günceller.
  Future<void> _onSafeZoneSaved(
    SafeZoneSaved event,
    Emitter<TrackerMapState> emit,
  ) async {
    final patient = state.selectedPatient;
    if (patient == null) return;

    final editing = state.editingSafeZone;
    final zoneName =
        event.name.trim().isEmpty ? 'Güvenli Bölge' : event.name.trim();

    final newSafeZone = SafeZoneEntity(
      id: editing?.id,
      name: zoneName,
      center: event.center,
      radiusInMeters: event.radiusInMeters,
      isActive: true,
    );

    final result = await _setSafeZoneUseCase(
      patientId: patient.id,
      safeZone: newSafeZone,
    );

    result.fold(
      (failure) => emit(state.copyWith(actionErrorMessage: failure.message)),
      (_) => emit(
        state.copyWith(
          isEditingSafeZone: false,
          clearEditingSafeZone: true,
        ),
      ),
    );
  }

  /// Seçili hastaya ait belirtilen güvenli bölgeyi siler.
  Future<void> _onSafeZoneRemoved(
    SafeZoneRemoved event,
    Emitter<TrackerMapState> emit,
  ) async {
    final patientId = state.selectedPatientId;
    final zoneId = event.safeZoneId ?? state.editingSafeZone?.id;
    if (patientId == null || zoneId == null || zoneId.isEmpty) return;

    final result = await _removeSafeZoneUseCase(
      patientId: patientId,
      safeZoneId: zoneId,
    );
    result.fold(
      (failure) => emit(state.copyWith(actionErrorMessage: failure.message)),
      (_) => emit(
        state.copyWith(
          isEditingSafeZone: false,
          clearEditingSafeZone: true,
        ),
      ),
    );
  }

  void _onErrorCleared(
    TrackerMapErrorCleared event,
    Emitter<TrackerMapState> emit,
  ) {
    emit(state.copyWith(clearActionError: true));
  }
}

class _FollowerLocationUpdated extends TrackerMapEvent {
  final LatLng location;

  const _FollowerLocationUpdated(this.location);

  @override
  List<Object?> get props => [location];
}

class _FollowerLocationStreamClosed extends TrackerMapEvent {
  const _FollowerLocationStreamClosed();
}

class _FollowerLocationResolutionTimedOut extends TrackerMapEvent {
  const _FollowerLocationResolutionTimedOut();
}
