import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mobile/features/patient/presentation/widgets/empty_medications_card.dart';
import 'package:mobile/features/patient/presentation/widgets/medication_progress_badge.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../medication/data/models/medicine_log_model.dart';
import '../../../medication/presentation/bloc/medicine_bloc.dart';
import '../../../medication/presentation/bloc/medicine_event.dart';
import '../../../medication/presentation/bloc/medicine_state.dart';
import '../bloc/patient_dashboard_bloc.dart';
import 'patient_medication_card.dart';

class PatientMedicationsSection extends StatelessWidget {
  final List<MedicineLogModel> todayMedicines;
  final bool isSendingSos;

  const PatientMedicationsSection({
    super.key,
    required this.todayMedicines,
    required this.isSendingSos,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Only show un-taken medicines on the dashboard, sorted by local schedule time.
    final sortedMedicines = todayMedicines.where((m) => m.status != 1).toList()
      ..sort(
        (a, b) => a.scheduledAt.toLocal().compareTo(b.scheduledAt.toLocal()),
      );

    final totalCount = todayMedicines.length;
    final takenCount = todayMedicines.where((m) => m.status == 1).length;
    final allTaken = totalCount > 0 && takenCount >= totalCount;
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          text: 'Bugünkü İlaçlar',
          trailing: totalCount > 0
              ? MedicationProgressBadge(
                  takenCount: takenCount,
                  totalCount: totalCount,
                  allTaken: allTaken,
                )
              : null,
        ),
        if (sortedMedicines.isEmpty)
          EmptyMedicationsCard(hasScheduledToday: totalCount > 0, theme: theme)
        else
          ...sortedMedicines.map((medicine) {
            final scheduledLocal = medicine.scheduledAt.toLocal();
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: PatientMedicationCard(
                name: medicine.medicineName,
                time: DateFormat('HH:mm').format(scheduledLocal),
                dosage: medicine.dosage,
                instructions: medicine.instructions,
                isTaken: medicine.status == 1,
                isMissed: medicine.status == 2,
                isFuture: scheduledLocal.isAfter(now),
                onTap: isSendingSos
                    ? null
                    : () => _openMedicationDetail(context, medicine),
                onMarkAsTaken: isSendingSos
                    ? null
                    : () {
                        context.read<PatientDashboardBloc>().add(
                          DashboardMedicineTakenEvent(medicine.id, 1),
                        );
                      },
              ),
            );
          }),
      ],
    );
  }

  Future<void> _openMedicationDetail(
    BuildContext context,
    MedicineLogModel medicine,
  ) async {
    final medicineBloc = context.read<MedicineBloc>();
    if (medicineBloc.state is MedicineInitial) {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        medicineBloc.add(
          LoadDailyMedicinesEvent(
            authState.user.id,
            DateTime.now(),
            loadMedicinesList: true,
          ),
        );
      }
    }

    final result = await context.pushNamed<bool>(
      'patient_medication_detail',
      pathParameters: {'id': medicine.id},
      queryParameters: {'date': DateTime.now().toIso8601String()},
      extra: medicine,
    );

    if (result == true && context.mounted) {
      context.read<PatientDashboardBloc>().add(
        const LoadPatientDashboardEvent(),
      );
    }
  }
}
