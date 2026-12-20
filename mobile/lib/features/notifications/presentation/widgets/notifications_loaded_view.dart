import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/alert_entity.dart';
import '../bloc/alert_bloc.dart';
import 'mark_all_read_button.dart';
import 'notifications_empty_view.dart';
import 'notifications_list_view.dart';

class NotificationsLoadedView extends StatelessWidget {
  final String patientId;
  final AlertLoaded state;
  final ValueNotifier<String?> openSwipeAlertId;
  final void Function(AlertEntity alert) onAlertTap;

  const NotificationsLoadedView({
    super.key,
    required this.patientId,
    required this.state,
    required this.openSwipeAlertId,
    required this.onAlertTap,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AlertBloc>();

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () {
            final completer = Completer<void>();
            bloc.add(
              RefreshPatientAlerts(
                patientId,
                silent: false,
                completer: completer,
              ),
            );
            return completer.future;
          },
          child: state.alerts.isEmpty
              ? const NotificationsEmptyView()
              : NotificationsListView(
                  alerts: state.alerts,
                  markingReadIds: state.markingReadIds,
                  hasUnread: state.unreadCount > 0,
                  openSwipeAlertId: openSwipeAlertId,
                  onMarkAsRead: (alert) =>
                      bloc.add(MarkAlertReadRequested(alert.id)),
                  onDelete: (alert) => bloc.add(DeleteAlertRequested(alert.id)),
                  onTap: onAlertTap,
                ),
        ),
        if (state.unreadCount > 0)
          MarkAllReadButton(
            isLoading: state.isMarkingAllRead,
            onPressed: () => bloc.add(MarkAllAlertsReadRequested(patientId)),
          ),
      ],
    );
  }
}
