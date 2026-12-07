import 'package:equatable/equatable.dart';
import '../../domain/entities/dashboard_summary.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

class LoadDashboard extends DashboardEvent {
  final String? patientId;
  final bool silent;

  const LoadDashboard(this.patientId, {this.silent = false});

  @override
  List<Object?> get props => [patientId, silent];
}

class RefreshDashboardIfStale extends DashboardEvent {
  final Duration staleDuration;
  final bool refreshPatientsIfFresh;

  const RefreshDashboardIfStale({
    this.staleDuration = const Duration(minutes: 1),
    this.refreshPatientsIfFresh = false,
  });

  @override
  List<Object?> get props => [staleDuration, refreshPatientsIfFresh];
}

class SelectPatient extends DashboardEvent {
  final String patientId;

  const SelectPatient(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

class ResetDashboard extends DashboardEvent {}

/// Refreshes only the followed patients list (`/api/Follower/my-patients`)
/// without re-fetching dashboard summary or care team endpoints.
class RefreshFollowedPatients extends DashboardEvent {
  const RefreshFollowedPatients();
}

/// Updates a single patient's `isPrimaryAdmin` flag locally without network calls.
class UpdateLocalPatientAdminStatus extends DashboardEvent {
  final String patientId;
  final bool isPrimaryAdmin;

  const UpdateLocalPatientAdminStatus({
    required this.patientId,
    required this.isPrimaryAdmin,
  });

  @override
  List<Object?> get props => [patientId, isPrimaryAdmin];
}

/// Updates the active patient's location/battery telemetry locally from SignalR
/// without issuing any REST requests.
class UpdateLocalPatientLocationTelemetry extends DashboardEvent {
  final String patientId;
  final double? latitude;
  final double? longitude;
  final PatientZoneStatus? zoneStatus;
  final DateTime? lastSeenAt;
  final int? batteryLevel;
  final bool? isCharging;

  const UpdateLocalPatientLocationTelemetry({
    required this.patientId,
    this.latitude,
    this.longitude,
    this.zoneStatus,
    this.lastSeenAt,
    this.batteryLevel,
    this.isCharging,
  });

  @override
  List<Object?> get props => [
    patientId,
    latitude,
    longitude,
    zoneStatus,
    lastSeenAt,
    batteryLevel,
    isCharging,
  ];
}

/// Enables or disables SignalR location hub subscription for the dashboard.
class SetDashboardRealtimeActive extends DashboardEvent {
  final bool isActive;

  const SetDashboardRealtimeActive(this.isActive);

  @override
  List<Object?> get props => [isActive];
}

