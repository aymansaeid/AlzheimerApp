import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:latlong2/latlong.dart';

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
  bool _followerLocationActive = false;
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
    on<_FollowerLocationResolutionTimedOut>(
      _onFollowerLocationResolutionTimedOut,
    );

    _networkSubscription = _careNetworkRepository.onNetworkChanged.listen((_) {
      if (!isClosed && _streamsStarted) {
        add(const TrackerMapRefreshRequested());
      }
    });
  }

  @override
  Future<void> close() {
    _networkSubscription?.cancel();
    _followerResolutionTimer?.cancel();
    _followerResolutionTimer = null;
    unawaited(_disconnectTrackingUseCase(clearCache: true));
    return super.close();
  }

  Future<void> _onStarted(
    TrackerMapStarted event,
    Emitter<TrackerMapState> emit,
  ) async {
    if (_streamsStarted) {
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

    // İki farklı stream'i (Hastalar + SignalR ve Takipçi Konumu) paralel başlatıyoruz
    await Future.wait([
      () async {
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
            errorMessage: error.toString(),
          ),
        );
      }(),
      _listenFollowerLocation(emit),
    ]);
  }

  Future<void> _onFollowerLocationTrackingRequested(
    FollowerLocationTrackingRequested event,
    Emitter<TrackerMapState> emit,
  ) async {
    if (_followerLocationActive) return;
    await _listenFollowerLocation(emit);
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

  Future<void> _listenFollowerLocation(Emitter<TrackerMapState> emit) async {
    _followerLocationActive = true;
    _followerResolutionTimer?.cancel();

    if (state.followerLocation == null) {
      emit(
        state.copyWith(followerLocationStatus: FollowerLocationStatus.resolving),
      );
      _followerResolutionTimer = Timer(const Duration(seconds: 3), () {
        if (!isClosed &&
            state.followerLocation == null &&
            state.followerLocationStatus == FollowerLocationStatus.resolving) {
          add(const _FollowerLocationResolutionTimedOut());
        }
      });
    }

    try {
      await emit.forEach<LatLng>(
        _getFollowerLocationStreamUseCase(),
        onData: (location) {
          _followerResolutionTimer?.cancel();
          _followerResolutionTimer = null;
          return state.copyWith(
            followerLocation: location,
            followerLocationStatus: FollowerLocationStatus.available,
          );
        },
      );
    } finally {
      _followerResolutionTimer?.cancel();
      _followerResolutionTimer = null;
      _followerLocationActive = false;
      if (state.followerLocation == null && !emit.isDone) {
        emit(
          state.copyWith(
            followerLocationStatus: FollowerLocationStatus.unavailable,
          ),
        );
      }
    }
  }

  Future<void> _onRefreshRequested(
    TrackerMapRefreshRequested event,
    Emitter<TrackerMapState> emit,
  ) async {
    await _loadPatients(emit, selectPatientId: event.selectPatientId);
  }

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

class _FollowerLocationResolutionTimedOut extends TrackerMapEvent {
  const _FollowerLocationResolutionTimedOut();
}
