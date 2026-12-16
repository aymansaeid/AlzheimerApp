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
import '../../../medication/presentation/pages/medicine_detail_screen.dart';
import '../bloc/patient_dashboard_bloc.dart';
import 'patient_medication_card.dart';

class PatientMedicationsSection extends StatefulWidget {
  final List<MedicineLogModel> todayMedicines;
  final bool isSendingSos;

  const PatientMedicationsSection({
    super.key,
    required this.todayMedicines,
    required this.isSendingSos,
  });

  @override
  State<PatientMedicationsSection> createState() =>
      _PatientMedicationsSectionState();
}

class _PatientMedicationsSectionState extends State<PatientMedicationsSection> {
  static const int _collapsedMaxCount = 3;
  bool _isExpanded = false;

  @override
  void didUpdateWidget(covariant PatientMedicationsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final untakenCount = widget.todayMedicines.where((m) => m.status != 1).length;
    if (_isExpanded && untakenCount <= _collapsedMaxCount) {
      _isExpanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Only show un-taken medicines on the dashboard, sorted by local schedule time.
    final sortedMedicines =
        widget.todayMedicines.where((m) => m.status != 1).toList()..sort(
          (a, b) => a.scheduledAt.toLocal().compareTo(b.scheduledAt.toLocal()),
        );

    final totalCount = widget.todayMedicines.length;
    final takenCount = widget.todayMedicines.where((m) => m.status == 1).length;
    final allTaken = totalCount > 0 && takenCount >= totalCount;
    final hasOverflow = sortedMedicines.length > _collapsedMaxCount;
    final visibleMedicines = hasOverflow && !_isExpanded
        ? sortedMedicines.take(_collapsedMaxCount).toList()
        : sortedMedicines;
    final remainingCount = sortedMedicines.length - _collapsedMaxCount;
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
        else ...[
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: Column(
              children: visibleMedicines.map((medicine) {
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
                    onTap: widget.isSendingSos
                        ? null
                        : () => _openMedicationDetail(context, medicine),
                    onMarkAsTaken: widget.isSendingSos
                        ? null
                        : () {
                            context.read<PatientDashboardBloc>().add(
                              DashboardMedicineTakenEvent(medicine.id, 1),
                            );
                          },
                  ),
                );
              }).toList(),
            ),
          ),
          if (hasOverflow)
            Center(
              child: TextButton.icon(
                onPressed: widget.isSendingSos
                    ? null
                    : () => setState(() => _isExpanded = !_isExpanded),
                icon: Icon(
                  _isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                ),
                label: Text(
                  _isExpanded
                      ? 'Daralt'
                      : 'Devamını göster ($remainingCount)',
                ),
              ),
            ),
        ],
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
      extra: MedicineDetailRouteArgs(
        bloc: medicineBloc,
        initialLog: medicine,
      ),
    );

    if (result == true && context.mounted) {
      context.read<PatientDashboardBloc>().add(
        const LoadPatientDashboardEvent(),
      );
    }
  }
}
