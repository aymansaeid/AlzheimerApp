import 'dart:async';
import 'package:equatable/equatable.dart';

abstract class AlertEvent extends Equatable {
  const AlertEvent();

  @override
  List<Object?> get props => [];
}

class LoadPatientAlerts extends AlertEvent {
  final String patientId;

  const LoadPatientAlerts(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

class RefreshPatientAlerts extends AlertEvent {
  final String patientId;
  final bool silent;
  final Completer<void>? completer;

  const RefreshPatientAlerts(
    this.patientId, {
    this.silent = true,
    this.completer,
  });

  @override
  List<Object?> get props => [patientId, silent];
}

class MarkAlertReadRequested extends AlertEvent {
  final String alertId;

  const MarkAlertReadRequested(this.alertId);

  @override
  List<Object?> get props => [alertId];
}

class MarkAllAlertsReadRequested extends AlertEvent {
  final String patientId;

  const MarkAllAlertsReadRequested(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

class DeleteAlertRequested extends AlertEvent {
  final String alertId;

  const DeleteAlertRequested(this.alertId);

  @override
  List<Object?> get props => [alertId];
}

class DeleteAllAlertsRequested extends AlertEvent {
  final String patientId;

  const DeleteAllAlertsRequested(this.patientId);

  @override
  List<Object?> get props => [patientId];
}
