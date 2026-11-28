import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../domain/entities/alert_entity.dart';
import '../../domain/usecases/get_patient_alerts.dart';
import '../../domain/usecases/mark_alert_as_read.dart';
import '../../domain/usecases/mark_all_alerts_as_read.dart';
import 'alert_event.dart';
import 'alert_state.dart';

export 'alert_event.dart';
export 'alert_state.dart';

@injectable
class AlertBloc extends Bloc<AlertEvent, AlertState> {
  final GetPatientAlerts getPatientAlerts;
  final MarkAlertAsRead markAlertAsRead;
  final MarkAllAlertsAsRead markAllAlertsAsRead;

  AlertBloc({
    required this.getPatientAlerts,
    required this.markAlertAsRead,
    required this.markAllAlertsAsRead,
  }) : super(AlertInitial()) {
    on<LoadPatientAlerts>(_onLoadPatientAlerts);
    on<RefreshPatientAlerts>(_onRefreshPatientAlerts);
    on<MarkAlertReadRequested>(_onMarkAlertReadRequested);
    on<MarkAllAlertsReadRequested>(_onMarkAllAlertsReadRequested);
  }

  List<AlertEntity> _sortAlerts(List<AlertEntity> alerts) {
    final sorted = List<AlertEntity>.from(alerts);
    sorted.sort((a, b) {
      if (a.isRead != b.isRead) {
        return a.isRead ? 1 : -1;
      }
      return b.sentAt.compareTo(a.sentAt);
    });
    return sorted;
  }

  Future<void> _onLoadPatientAlerts(
    LoadPatientAlerts event,
    Emitter<AlertState> emit,
  ) async {
    emit(AlertLoading());
    final result = await getPatientAlerts(event.patientId);
    result.fold(
      (failure) => emit(AlertError(failure.message)),
      (alerts) => emit(AlertLoaded(alerts: _sortAlerts(alerts))),
    );
  }

  Future<void> _onRefreshPatientAlerts(
    RefreshPatientAlerts event,
    Emitter<AlertState> emit,
  ) async {
    try {
      final currentState = state;
      final result = await getPatientAlerts(event.patientId);
      result.fold(
        (failure) {
          if (currentState is AlertLoaded) {
            emit(currentState.copyWith(actionError: failure.message));
          } else {
            emit(AlertError(failure.message));
          }
        },
        (alerts) => emit(AlertLoaded(alerts: _sortAlerts(alerts))),
      );
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    }
  }

  Future<void> _onMarkAlertReadRequested(
    MarkAlertReadRequested event,
    Emitter<AlertState> emit,
  ) async {
    final currentState = state;
    if (currentState is! AlertLoaded) return;

    final targetAlert = currentState.alerts.cast<AlertEntity?>().firstWhere(
      (a) => a?.id == event.alertId,
      orElse: () => null,
    );
    if (targetAlert == null ||
        targetAlert.isRead ||
        currentState.markingReadIds.contains(event.alertId)) {
      return;
    }

    emit(
      currentState.copyWith(
        markingReadIds: {...currentState.markingReadIds, event.alertId},
        clearActionError: true,
      ),
    );

    final result = await markAlertAsRead(event.alertId);

    final latestState = state;
    if (latestState is! AlertLoaded) return;

    final updatedMarkingIds = Set<String>.from(latestState.markingReadIds)
      ..remove(event.alertId);

    result.fold(
      (failure) {
        emit(
          latestState.copyWith(
            markingReadIds: updatedMarkingIds,
            actionError: failure.message,
          ),
        );
      },
      (_) {
        final updatedAlerts = latestState.alerts.map((alert) {
          if (alert.id == event.alertId) {
            return alert.copyWith(isRead: true);
          }
          return alert;
        }).toList();

        emit(
          latestState.copyWith(
            alerts: _sortAlerts(updatedAlerts),
            markingReadIds: updatedMarkingIds,
            clearActionError: true,
          ),
        );
      },
    );
  }

  Future<void> _onMarkAllAlertsReadRequested(
    MarkAllAlertsReadRequested event,
    Emitter<AlertState> emit,
  ) async {
    final currentState = state;
    if (currentState is! AlertLoaded ||
        currentState.isMarkingAllRead ||
        currentState.unreadCount == 0) {
      return;
    }

    final unreadIds = currentState.alerts
        .where((a) => !a.isRead)
        .map((a) => a.id)
        .toList();

    emit(
      currentState.copyWith(
        isMarkingAllRead: true,
        clearActionError: true,
      ),
    );

    final result = await markAllAlertsAsRead(unreadIds);

    final latestState = state;
    if (latestState is! AlertLoaded) return;

    result.fold(
      (failure) {
        emit(
          latestState.copyWith(
            isMarkingAllRead: false,
            actionError: failure.message,
          ),
        );
      },
      (succeededIds) {
        final succeededSet = succeededIds.toSet();
        final updatedAlerts = latestState.alerts.map((alert) {
          if (succeededSet.contains(alert.id)) {
            return alert.copyWith(isRead: true);
          }
          return alert;
        }).toList();

        final allSucceeded = succeededIds.length == unreadIds.length;
        emit(
          latestState.copyWith(
            alerts: _sortAlerts(updatedAlerts),
            isMarkingAllRead: false,
            actionError: allSucceeded
                ? null
                : 'Bazı bildirimler işaretlenemedi.',
            clearActionError: allSucceeded,
          ),
        );
      },
    );
  }
}
