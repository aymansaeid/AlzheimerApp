import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../bloc/alert_bloc.dart';
import '../helpers/alert_tap_navigator.dart';
import '../widgets/delete_all_alerts_dialog.dart';
import '../widgets/notifications_app_bar.dart';
import '../widgets/notifications_loaded_view.dart';

class NotificationsScreen extends StatelessWidget {
  final String patientId;
  final String? patientName;
  final bool isPrimaryAdmin;

  const NotificationsScreen({
    super.key,
    required this.patientId,
    this.patientName,
    this.isPrimaryAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AlertBloc>()..add(LoadPatientAlerts(patientId)),
      child: _NotificationsView(
        patientId: patientId,
        patientName: patientName,
        isPrimaryAdmin: isPrimaryAdmin,
      ),
    );
  }
}

class _NotificationsView extends StatefulWidget {
  final String patientId;
  final String? patientName;
  final bool isPrimaryAdmin;

  const _NotificationsView({
    required this.patientId,
    this.patientName,
    this.isPrimaryAdmin = false,
  });

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView> {
  final ValueNotifier<String?> _openSwipeAlertId = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _openSwipeAlertId.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final alertBloc = context.read<AlertBloc>();
    final confirmed = await DeleteAllAlertsDialog.show(context);

    if (confirmed == true && mounted) {
      _openSwipeAlertId.value = null;
      alertBloc.add(DeleteAllAlertsRequested(widget.patientId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NotificationsAppBar(
        patientName: widget.patientName,
        onDeleteAllPressed: () => _confirmDeleteAll(context),
      ),
      body: BlocConsumer<AlertBloc, AlertState>(
        listener: (context, state) {
          if (state is AlertLoaded && state.actionError != null) {
            AppSnackBar.showError(context, state.actionError!);
          }
        },
        builder: (context, state) {
          if (state is AlertInitial || state is AlertLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is AlertError) {
            return AppErrorView(
              message: state.message,
              onRetry: () => context.read<AlertBloc>().add(
                LoadPatientAlerts(widget.patientId),
              ),
            );
          }

          if (state is AlertLoaded) {
            return NotificationsLoadedView(
              patientId: widget.patientId,
              state: state,
              openSwipeAlertId: _openSwipeAlertId,
              onAlertTap: (alert) => AlertTapNavigator.handleTap(
                context,
                alert: alert,
                fallbackPatientId: widget.patientId,
                isPrimaryAdmin: widget.isPrimaryAdmin,
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
