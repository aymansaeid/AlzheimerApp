import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../caregiver/presentation/bloc/dashboard_bloc.dart';

class MedicineAddFab extends StatelessWidget {
  final DateTime selectedDate;
  final VoidCallback onAdded;

  const MedicineAddFab({
    super.key,
    required this.selectedDate,
    required this.onAdded,
  });

  @override
  Widget build(BuildContext context) {
    final dashboardState = context.watch<DashboardBloc>().state;
    if (dashboardState is! DashboardLoaded ||
        !dashboardState.isCurrentPatientAdmin) {
      return const SizedBox.shrink();
    }

    return FloatingActionButton(
      child: const Icon(Icons.add),
      onPressed: () async {
        final result = await context.pushNamed<bool>(
          'caregiver_medication_form',
          queryParameters: {
            'patientId': dashboardState.summary.patientId,
            'date': selectedDate.toIso8601String(),
          },
        );
        if (result == true && context.mounted) {
          onAdded();
        }
      },
    );
  }
}
