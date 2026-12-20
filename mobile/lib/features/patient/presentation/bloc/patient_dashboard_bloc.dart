import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/cache/app_image_cache_manager.dart';
import 'package:mobile/features/medication/domain/usecases/mark_medicine_as_taken_usecase.dart';
import 'package:mobile/features/notifications/domain/usecases/trigger_emergency_alert.dart';
import '../../domain/usecases/get_patient_dashboard_usecase.dart';
import 'patient_dashboard_event.dart';
import 'patient_dashboard_state.dart';
export 'patient_dashboard_event.dart';
export 'patient_dashboard_state.dart';

@injectable
class PatientDashboardBloc
    extends Bloc<PatientDashboardEvent, PatientDashboardState> {
  final GetPatientDashboardUseCase getPatientDashboardUseCase;
  final MarkMedicineAsTakenUseCase markMedicineAsTakenUseCase;
  final TriggerEmergencyAlert triggerEmergencyAlert;

  PatientDashboardBloc(
    this.getPatientDashboardUseCase,
    this.markMedicineAsTakenUseCase,
    this.triggerEmergencyAlert,
  ) : super(const PatientDashboardInitial()) {
    on<LoadPatientDashboardEvent>(_onLoadPatientDashboard);
    on<DashboardMedicineTakenEvent>(_onDashboardMedicineTaken);
    on<TriggerEmergencySosEvent>(_onTriggerEmergencySos);
  }

  Future<void> _onLoadPatientDashboard(
    LoadPatientDashboardEvent event,
    Emitter<PatientDashboardState> emit,
  ) async {
    if (!event.silent) {
      emit(const PatientDashboardLoading());
    }
    final result = await getPatientDashboardUseCase();
    result.fold(
      (failure) {
        if (event.silent && state is PatientDashboardLoaded) return;
        emit(PatientDashboardError(failure.message));
      },
      (dashboardData) {
        for (final lo in dashboardData.lovedOnes) {
          AppImageCacheManager.trackProfilePhotoUrl(
            lo.followerId,
            lo.profilePhotoUrl,
          );
        }
        emit(PatientDashboardLoaded(dashboardData));
      },
    );
  }

  Future<void> _onDashboardMedicineTaken(
    DashboardMedicineTakenEvent event,
    Emitter<PatientDashboardState> emit,
  ) async {
    final result = await markMedicineAsTakenUseCase(event.logId, event.status);
    await result.fold(
      (failure) async => emit(PatientDashboardError(failure.message)),
      (_) async {
        final dashboardResult = await getPatientDashboardUseCase();
        dashboardResult.fold(
          (failure) => emit(PatientDashboardError(failure.message)),
          (dashboardData) {
            for (final lo in dashboardData.lovedOnes) {
              AppImageCacheManager.trackProfilePhotoUrl(
                lo.followerId,
                lo.profilePhotoUrl,
              );
            }
            emit(PatientDashboardLoaded(dashboardData));
          },
        );
      },
    );
  }

  Future<void> _onTriggerEmergencySos(
    TriggerEmergencySosEvent event,
    Emitter<PatientDashboardState> emit,
  ) async {
    final currentState = state;
    if (currentState is! PatientDashboardLoaded || currentState.isSendingSos) {
      return;
    }

    emit(
      currentState.copyWith(
        isSendingSos: true,
        sosFeedbackMessage: currentState.sosFeedbackMessage,
      ),
    );

    final pos = await _resolveBestEffortPosition();
    final result = await triggerEmergencyAlert(
      latitude: pos?.latitude,
      longitude: pos?.longitude,
    );

    final latestState = state;
    final baseState = latestState is PatientDashboardLoaded
        ? latestState
        : currentState;

    result.fold(
      (failure) => emit(
        baseState.copyWith(
          isSendingSos: false,
          sosFeedbackId: baseState.sosFeedbackId + 1,
          sosFeedbackMessage: failure.message,
          sosIsError: true,
        ),
      ),
      (_) => emit(
        baseState.copyWith(
          isSendingSos: false,
          sosFeedbackId: baseState.sosFeedbackId + 1,
          sosFeedbackMessage: 'Yakınlarınıza haber verildi',
          sosIsError: false,
        ),
      ),
    );
  }

  Future<Position?> _resolveBestEffortPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }
}
