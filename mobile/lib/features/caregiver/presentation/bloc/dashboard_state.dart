import 'package:equatable/equatable.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/followed_patient.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {
  final List<FollowedPatient>? patients;
  final String? loadingPatientId;
  final DashboardSummary? previousSummary;
  final bool isCurrentPatientAdmin;

  const DashboardLoading({
    this.patients,
    this.loadingPatientId,
    this.previousSummary,
    this.isCurrentPatientAdmin = false,
  });

  @override
  List<Object?> get props => [
    patients,
    loadingPatientId,
    previousSummary,
    isCurrentPatientAdmin,
  ];
}

class DashboardLoaded extends DashboardState {
  final DashboardSummary summary;
  final List<FollowedPatient> patients;
  final bool isCurrentPatientAdmin;

  const DashboardLoaded({
    required this.summary,
    required this.patients,
    required this.isCurrentPatientAdmin,
  });

  @override
  List<Object?> get props => [summary, patients, isCurrentPatientAdmin];
}

class DashboardNoPatients extends DashboardState {}

class DashboardEmptyPatients extends DashboardState {}

class DashboardError extends DashboardState {
  final String message;
  final List<FollowedPatient>? patients;

  const DashboardError(this.message, {this.patients});

  @override
  List<Object?> get props => [message, patients];
}
