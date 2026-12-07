import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/followed_patient.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../../domain/usecases/get_dashboard_summary.dart';
import '../../domain/usecases/get_followed_patients.dart';
import '../../../care_network/domain/repositories/care_network_repository.dart';
import '../../../map_viewer/data/datasources/location_hub_data_source.dart';
import '../../../medication/domain/repositories/medicine_repository.dart';
import '../../../notifications/domain/entities/notification_payload.dart';
import '../../../notifications/domain/repositories/alert_repository.dart';
import '../../../notifications/service/notification_service.dart';
import '../../../onboarding/domain/repositories/follower_repository.dart';
import 'dashboard_event.dart';
import 'dashboard_state.dart';

export 'dashboard_event.dart';
export 'dashboard_state.dart';

@injectable
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final GetFollowedPatients getFollowedPatients;
  final GetDashboardSummary getDashboardSummary;
  final DashboardRepository dashboardRepository;
  final CareNetworkRepository careNetworkRepository;
  final FollowerRepository followerRepository;
  final MedicineRepository medicineRepository;
  final AlertRepository alertRepository;
  final NotificationService notificationService;
  final LocationHubDataSource locationHubDataSource;

  // Track the target patient ID currently being loaded
  String? _currentlyLoadingPatientId;
  DateTime? _lastFetchedAt;
  bool _isRealtimeActive = true;
  StreamSubscription? _networkSubscription;
  StreamSubscription? _adminTransferredSubscription;
  StreamSubscription? _inviteSubscription;
  StreamSubscription? _medicineSubscription;
  StreamSubscription? _alertsSubscription;
  StreamSubscription? _careTeamNotificationSubscription;
  StreamSubscription? _alertReceivedNotificationSubscription;
  StreamSubscription<NotificationPayload>? _locationStatusNotificationSubscription;
  StreamSubscription<Map<String, dynamic>>? _locationHubSubscription;

  DashboardBloc({
    required this.getFollowedPatients,
    required this.getDashboardSummary,
    required this.dashboardRepository,
    required this.careNetworkRepository,
    required this.followerRepository,
    required this.medicineRepository,
    required this.alertRepository,
    required this.notificationService,
    required this.locationHubDataSource,
  }) : super(DashboardInitial()) {
    on<LoadDashboard>(_onLoadDashboard);
    on<RefreshDashboardIfStale>(_onRefreshDashboardIfStale);
    on<SelectPatient>(_onSelectPatient);
    on<ResetDashboard>(_onResetDashboard);
    on<RefreshFollowedPatients>(_onRefreshFollowedPatients);
    on<UpdateLocalPatientAdminStatus>(_onUpdateLocalPatientAdminStatus);
    on<UpdateLocalPatientLocationTelemetry>(
      _onUpdateLocalPatientLocationTelemetry,
    );
    on<SetDashboardRealtimeActive>(_onSetDashboardRealtimeActive);

    _networkSubscription = careNetworkRepository.onNetworkChanged.listen((_) {
      add(const LoadDashboard(null));
    });

    _adminTransferredSubscription =
        careNetworkRepository.onAdminTransferred.listen((patientId) {
      add(
        UpdateLocalPatientAdminStatus(
          patientId: patientId,
          isPrimaryAdmin: false,
        ),
      );
    });

    _inviteSubscription = followerRepository.onInviteAccepted.listen((_) {
      add(const RefreshFollowedPatients());
    });

    _medicineSubscription = medicineRepository.onMedicinesChanged.listen((_) {
      final activeId = state is DashboardLoaded
          ? (state as DashboardLoaded).summary.patientId
          : _currentlyLoadingPatientId;
      add(LoadDashboard(activeId));
    });

    _alertsSubscription = alertRepository.onAlertsChanged.listen((_) {
      final activeId = state is DashboardLoaded
          ? (state as DashboardLoaded).summary.patientId
          : _currentlyLoadingPatientId;
      if (activeId != null && activeId.isNotEmpty) {
        add(LoadDashboard(activeId, silent: true));
      }
    });

    _careTeamNotificationSubscription =
        notificationService.onCareTeamEvent.listen((payload) {
      add(const RefreshFollowedPatients());
      if (payload.actionType == NotificationActionType.roleUpdated) {
        final activeId = state is DashboardLoaded
            ? (state as DashboardLoaded).summary.patientId
            : _currentlyLoadingPatientId;
        if (activeId != null &&
            activeId.isNotEmpty &&
            (payload.patientId == null || payload.patientId == activeId)) {
          add(LoadDashboard(activeId, silent: true));
        }
      }
    });

    _alertReceivedNotificationSubscription =
        notificationService.onAlertReceived.listen((payload) {
      final activeId = state is DashboardLoaded
          ? (state as DashboardLoaded).summary.patientId
          : _currentlyLoadingPatientId;
      if (activeId != null &&
          activeId.isNotEmpty &&
          (payload.patientId == null || payload.patientId == activeId)) {
        add(LoadDashboard(activeId, silent: true));
      }
    });

    _locationStatusNotificationSubscription =
        notificationService.onLocationStatusUpdated.listen((payload) {
      final activeId = state is DashboardLoaded
          ? (state as DashboardLoaded).summary.patientId
          : _currentlyLoadingPatientId;
      if (activeId != null &&
          activeId.isNotEmpty &&
          (payload.patientId == null || payload.patientId == activeId)) {
        add(LoadDashboard(activeId, silent: true));
      }
    });

    _locationHubSubscription =
        locationHubDataSource.locationUpdates.listen(_onLocationHubPayload);
  }

  void _connectLocationHubSafely(List<FollowedPatient> patients) {
    if (!_isRealtimeActive) return;
    final ids = patients.map((p) => p.patientId).where((id) => id.isNotEmpty);
    if (ids.isEmpty) return;
    unawaited(
      locationHubDataSource.connectAndSubscribe(ids).catchError((_) {}),
    );
  }

  void _onSetDashboardRealtimeActive(
    SetDashboardRealtimeActive event,
    Emitter<DashboardState> emit,
  ) {
    _isRealtimeActive = event.isActive;
    if (_isRealtimeActive && state is DashboardLoaded) {
      _connectLocationHubSafely((state as DashboardLoaded).patients);
    }
  }

  void _onLocationHubPayload(Map<String, dynamic> payload) {
    final patientId = payload['patientId']?.toString();
    if (patientId == null || patientId.isEmpty) return;

    final latitude = (payload['latitude'] as num?)?.toDouble();
    final longitude = (payload['longitude'] as num?)?.toDouble();

    PatientZoneStatus? zoneStatus = PatientZoneStatus.fromInt(
      (payload['zoneStatus'] as num?)?.toInt(),
    );
    if (zoneStatus == null && payload['isOutsideZone'] is bool) {
      zoneStatus = (payload['isOutsideZone'] as bool)
          ? PatientZoneStatus.outsideSafeZone
          : PatientZoneStatus.insideSafeZone;
    }

    final recordedAtRaw = payload['recordedAt'];
    final lastSeenAt = recordedAtRaw != null
        ? DateTime.tryParse(recordedAtRaw.toString())?.toLocal()
        : null;

    final batteryLevel = (payload['batteryLevel'] as num?)?.toInt();
    final isCharging = payload['isCharging'] as bool?;

    if (latitude == null &&
        longitude == null &&
        zoneStatus == null &&
        lastSeenAt == null &&
        batteryLevel == null &&
        isCharging == null) {
      return;
    }

    add(
      UpdateLocalPatientLocationTelemetry(
        patientId: patientId,
        latitude: latitude,
        longitude: longitude,
        zoneStatus: zoneStatus,
        lastSeenAt: lastSeenAt,
        batteryLevel: batteryLevel,
        isCharging: isCharging,
      ),
    );
  }

  @override
  Future<void> close() {
    _networkSubscription?.cancel();
    _adminTransferredSubscription?.cancel();
    _inviteSubscription?.cancel();
    _medicineSubscription?.cancel();
    _alertsSubscription?.cancel();
    _careTeamNotificationSubscription?.cancel();
    _alertReceivedNotificationSubscription?.cancel();
    _locationStatusNotificationSubscription?.cancel();
    _locationHubSubscription?.cancel();
    return super.close();
  }

  void _onResetDashboard(ResetDashboard event, Emitter<DashboardState> emit) {
    _currentlyLoadingPatientId = null;
    _lastFetchedAt = null;
    emit(DashboardInitial());
  }

  void _onRefreshDashboardIfStale(
    RefreshDashboardIfStale event,
    Emitter<DashboardState> emit,
  ) {
    if (state is DashboardLoading) return;

    if (state is! DashboardLoaded) {
      if (state is DashboardInitial || state is DashboardError) {
        add(const LoadDashboard(null));
      }
      return;
    }

    if (_lastFetchedAt != null &&
        DateTime.now().difference(_lastFetchedAt!) < event.staleDuration) {
      if (event.refreshPatientsIfFresh) {
        add(const RefreshFollowedPatients());
      }
      return;
    }

    final currentState = state as DashboardLoaded;
    add(LoadDashboard(currentState.summary.patientId, silent: true));
  }

  Future<void> _onRefreshFollowedPatients(
    RefreshFollowedPatients event,
    Emitter<DashboardState> emit,
  ) async {
    if (state is! DashboardLoaded) {
      add(const LoadDashboard(null));
      return;
    }

    final currentState = state as DashboardLoaded;
    final patientsResult = await getFollowedPatients();

    patientsResult.fold(
      (_) {
        // Keep current state if background my-patients refresh fails.
      },
      (patients) {
        if (patients.isEmpty) {
          unawaited(dashboardRepository.clearLastSelectedPatientId());
          emit(DashboardEmptyPatients());
          return;
        }

        _connectLocationHubSafely(patients);

        final activePatientId = currentState.summary.patientId;
        final currentPatient = patients.cast<FollowedPatient?>().firstWhere(
          (p) => p?.patientId == activePatientId,
          orElse: () => null,
        );

        // If the active patient was removed (e.g., CARE_TEAM_REMOVED), switch to the first available.
        if (currentPatient == null) {
          add(LoadDashboard(patients.first.patientId));
          return;
        }

        emit(
          DashboardLoaded(
            summary: currentState.summary.copyWith(
              currentUserIsAdmin: currentPatient.isPrimaryAdmin,
            ),
            patients: patients,
            isCurrentPatientAdmin: currentPatient.isPrimaryAdmin,
          ),
        );
      },
    );
  }

  void _onUpdateLocalPatientAdminStatus(
    UpdateLocalPatientAdminStatus event,
    Emitter<DashboardState> emit,
  ) {
    if (state is! DashboardLoaded) return;

    final currentState = state as DashboardLoaded;
    final updatedPatients = currentState.patients.map((patient) {
      if (patient.patientId == event.patientId) {
        return patient.copyWith(isPrimaryAdmin: event.isPrimaryAdmin);
      }
      return patient;
    }).toList();

    final isCurrentAdmin = currentState.summary.patientId == event.patientId
        ? event.isPrimaryAdmin
        : currentState.isCurrentPatientAdmin;

    emit(
      DashboardLoaded(
        summary: currentState.summary,
        patients: updatedPatients,
        isCurrentPatientAdmin: isCurrentAdmin,
      ),
    );
  }

  void _onUpdateLocalPatientLocationTelemetry(
    UpdateLocalPatientLocationTelemetry event,
    Emitter<DashboardState> emit,
  ) {
    if (state is! DashboardLoaded) return;

    final currentState = state as DashboardLoaded;
    if (currentState.summary.patientId != event.patientId) return;

    final updatedSummary = currentState.summary.copyWith(
      lastLatitude: event.latitude,
      lastLongitude: event.longitude,
      zoneStatus: event.zoneStatus,
      lastSeenAt: event.lastSeenAt,
      batteryLevel: event.batteryLevel,
      isCharging: event.isCharging,
    );

    if (updatedSummary == currentState.summary) return;

    emit(
      DashboardLoaded(
        summary: updatedSummary,
        patients: currentState.patients,
        isCurrentPatientAdmin: currentState.isCurrentPatientAdmin,
      ),
    );
  }

  Future<void> _onLoadDashboard(
    LoadDashboard event,
    Emitter<DashboardState> emit,
  ) async {
    // Keep a local copy of the target ID that triggered this handler
    final String? localPatientId = event.patientId;
    _currentlyLoadingPatientId = localPatientId;

    final bool isSilent = event.silent && state is DashboardLoaded;

    // Dynamically extract already loaded patients list from the current state
    List<FollowedPatient>? existingPatients;
    if (state is DashboardLoaded) {
      existingPatients = (state as DashboardLoaded).patients;
    } else if (state is DashboardLoading) {
      existingPatients = (state as DashboardLoading).patients;
    } else if (state is DashboardError) {
      existingPatients = (state as DashboardError).patients;
    }

    if (!isSilent) {
      emit(
        DashboardLoading(
          patients: existingPatients,
          loadingPatientId: localPatientId,
        ),
      );
    }

    // 1. Fetch followed patients list dynamically
    final patientsResult = await getFollowedPatients();

    // RACE CONDITION CHECK: If local ID doesn't match the active ID anymore, exit immediately!
    if (localPatientId != _currentlyLoadingPatientId) return;

    await patientsResult.fold(
      (failure) async {
        if (!isSilent) {
          emit(DashboardError(failure.message, patients: existingPatients));
        }
      },
      (patients) async {
        // 2. If caregiver has no followed patients, yield fallback state
        if (patients.isEmpty) {
          unawaited(dashboardRepository.clearLastSelectedPatientId());
          emit(DashboardEmptyPatients());
          return;
        }

        _connectLocationHubSafely(patients);

        // 3. Determine preferred patient ID (explicit event param or stored last selection)
        final String? preferredPatientId =
            (localPatientId != null && localPatientId.isNotEmpty)
            ? localPatientId
            : await dashboardRepository.getLastSelectedPatientId();

        // RACE CONDITION CHECK after awaiting storage
        if (localPatientId != _currentlyLoadingPatientId) return;

        // Validate against fetched followed patients list; fallback to the first patient
        final bool isStillFollowed =
            preferredPatientId != null &&
            patients.any((p) => p.patientId == preferredPatientId);
        final String targetPatientId =
            isStillFollowed ? preferredPatientId : patients.first.patientId;

        // Update class level loader ID to reflect targetPatientId and persist choice
        _currentlyLoadingPatientId = targetPatientId;
        unawaited(dashboardRepository.saveLastSelectedPatientId(targetPatientId));

        // 4. Fetch the selected patient's dashboard summary details
        final summaryResult = await getDashboardSummary(targetPatientId);

        // RACE CONDITION CHECK: If target ID doesn't match the active ID anymore, exit immediately!
        if (targetPatientId != _currentlyLoadingPatientId) return;

        summaryResult.fold(
          (failure) {
            if (!isSilent) {
              emit(DashboardError(failure.message, patients: patients));
            }
          },
          (summary) {
            final currentPatient = patients.cast<FollowedPatient?>().firstWhere(
              (p) => p?.patientId == targetPatientId,
              orElse: () => null,
            );

            final isAdmin =
                summary.currentUserIsAdmin ??
                currentPatient?.isPrimaryAdmin ??
                false;
            _lastFetchedAt = DateTime.now();

            // Hesaplanan değer, temiz bir şekilde paketlenip State'e verilir.
            emit(
              DashboardLoaded(
                summary: summary,
                patients: patients,
                isCurrentPatientAdmin: isAdmin,
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _onSelectPatient(
    SelectPatient event,
    Emitter<DashboardState> emit,
  ) async {
    // If we are already loading or loaded this patient, ignore the click!
    if (_currentlyLoadingPatientId == event.patientId) return;

    _currentlyLoadingPatientId = event.patientId;
    unawaited(dashboardRepository.saveLastSelectedPatientId(event.patientId));

    // Extract already loaded patients list & previous summary from current state
    List<FollowedPatient>? existingPatients;
    DashboardSummary? previousSummary;
    bool previousIsAdmin = false;
    if (state is DashboardLoaded) {
      final loaded = state as DashboardLoaded;
      existingPatients = loaded.patients;
      previousSummary = loaded.summary;
      previousIsAdmin = loaded.isCurrentPatientAdmin;
    } else if (state is DashboardLoading) {
      final loading = state as DashboardLoading;
      existingPatients = loading.patients;
      previousSummary = loading.previousSummary;
      previousIsAdmin = loading.isCurrentPatientAdmin;
    } else if (state is DashboardError) {
      existingPatients = (state as DashboardError).patients;
    }

    // If patients list is null or empty, fallback to LoadDashboard
    if (existingPatients == null || existingPatients.isEmpty) {
      add(LoadDashboard(event.patientId));
      return;
    }

    emit(
      DashboardLoading(
        patients: existingPatients,
        loadingPatientId: event.patientId,
        previousSummary: previousSummary,
        isCurrentPatientAdmin: previousIsAdmin,
      ),
    );

    // Fetch the selected patient's dashboard summary details directly
    final summaryResult = await getDashboardSummary(event.patientId);

    // RACE CONDITION CHECK: If target ID doesn't match the active ID anymore, exit immediately!
    if (event.patientId != _currentlyLoadingPatientId) return;

    summaryResult.fold(
      (failure) =>
          emit(DashboardError(failure.message, patients: existingPatients)),
      (summary) {
        final patients = existingPatients!;
        final currentPatient = patients.cast<FollowedPatient?>().firstWhere(
          (p) => p?.patientId == event.patientId,
          orElse: () => null,
        );

        final isAdmin =
            summary.currentUserIsAdmin ??
            currentPatient?.isPrimaryAdmin ??
            false;
        _lastFetchedAt = DateTime.now();

        emit(
          DashboardLoaded(
            summary: summary,
            patients: patients,
            isCurrentPatientAdmin: isAdmin,
          ),
        );
      },
    );
  }
}
