import 'package:equatable/equatable.dart';
import '../../domain/entities/patient_dashboard.dart';

abstract class PatientDashboardState extends Equatable {
  const PatientDashboardState();

  @override
  List<Object?> get props => [];
}

class PatientDashboardInitial extends PatientDashboardState {
  const PatientDashboardInitial();
}

class PatientDashboardLoading extends PatientDashboardState {
  const PatientDashboardLoading();
}

class PatientDashboardLoaded extends PatientDashboardState {
  final PatientDashboard dashboardData;
  final bool isSendingSos;
  final String? sosFeedbackMessage;
  final bool sosIsError;
  final int sosFeedbackId;

  const PatientDashboardLoaded(
    this.dashboardData, {
    this.isSendingSos = false,
    this.sosFeedbackMessage,
    this.sosIsError = false,
    this.sosFeedbackId = 0,
  });

  PatientDashboardLoaded copyWith({
    PatientDashboard? dashboardData,
    bool? isSendingSos,
    String? sosFeedbackMessage,
    bool? sosIsError,
    int? sosFeedbackId,
  }) {
    return PatientDashboardLoaded(
      dashboardData ?? this.dashboardData,
      isSendingSos: isSendingSos ?? this.isSendingSos,
      sosFeedbackMessage: sosFeedbackMessage,
      sosIsError: sosIsError ?? this.sosIsError,
      sosFeedbackId: sosFeedbackId ?? this.sosFeedbackId,
    );
  }

  @override
  List<Object?> get props => [
    dashboardData,
    isSendingSos,
    sosFeedbackMessage,
    sosIsError,
    sosFeedbackId,
  ];
}

class PatientDashboardError extends PatientDashboardState {
  final String message;

  const PatientDashboardError(this.message);

  @override
  List<Object?> get props => [message];
}
