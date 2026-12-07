import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../bloc/patient_dashboard_bloc.dart';
import '../widgets/patient_dashboard_loaded_view.dart';

class PatientDashboardScreen extends StatelessWidget {
  const PatientDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          getIt<PatientDashboardBloc>()..add(const LoadPatientDashboardEvent()),
      child: const PatientDashboardView(),
    );
  }
}

class PatientDashboardView extends StatelessWidget {
  const PatientDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocConsumer<PatientDashboardBloc, PatientDashboardState>(
        listenWhen: (previous, current) {
          if (current is! PatientDashboardLoaded) return false;
          if (previous is! PatientDashboardLoaded) {
            return current.sosFeedbackId > 0;
          }
          return previous.sosFeedbackId != current.sosFeedbackId;
        },
        listener: (context, state) {
          if (state is PatientDashboardLoaded &&
              state.sosFeedbackMessage != null &&
              state.sosFeedbackMessage!.isNotEmpty) {
            if (state.sosIsError) {
              AppSnackBar.showError(context, state.sosFeedbackMessage!);
            } else {
              AppSnackBar.showSuccess(context, state.sosFeedbackMessage!);
            }
          }
        },
        builder: (context, state) {
          if (state is PatientDashboardLoading ||
              state is PatientDashboardInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is PatientDashboardError) {
            return AppErrorView(
              message: state.message,
              onRetry: () {
                context.read<PatientDashboardBloc>().add(
                  const LoadPatientDashboardEvent(),
                );
              },
            );
          }
          if (state is PatientDashboardLoaded) {
            return PatientDashboardLoadedView(state: state);
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
