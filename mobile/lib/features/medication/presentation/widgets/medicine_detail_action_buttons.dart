import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/theme/app_theme.dart';
import '../bloc/medicine_bloc.dart';
import '../bloc/medicine_event.dart';
import '../bloc/medicine_state.dart';
import '../../domain/entities/medicine_log.dart';

class MedicineDetailActionButtons extends StatelessWidget {
  final MedicineLog medication;
  final bool isPatient;
  final bool isPrimaryAdmin;
  final bool isFuture;
  final DateTime selectedDate;
  final String? patientIdOverride;
  final bool useRootFormRoute;

  const MedicineDetailActionButtons({
    super.key,
    required this.medication,
    required this.isPatient,
    this.isPrimaryAdmin = false,
    required this.isFuture,
    required this.selectedDate,
    this.patientIdOverride,
    this.useRootFormRoute = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isPatient) {
      return _buildPatientButton(context);
    } else if (isPrimaryAdmin) {
      return _buildCaregiverButtons(context);
    }
    return const SizedBox.shrink();
  }

  Widget _buildPatientButton(BuildContext context) {
    final today = DateTime.now();
    final isToday =
        selectedDate.year == today.year &&
        selectedDate.month == today.month &&
        selectedDate.day == today.day;

    final isTaken = medication.isTaken;
    final isMissed = medication.isMissed;
    final isUnTaken = medication.isUnTaken;

    if (!isToday && isTaken) {
      return const SizedBox.shrink();
    }

    if (isFuture && isUnTaken) {
      final theme = Theme.of(context);
      final colorScheme = theme.colorScheme;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: AppRadius.lg,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.schedule_rounded,
              color: colorScheme.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'İlaç Saati Henüz Gelmedi',
              style: AppTextStyles.cardTitle(
                context,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final canTake = isUnTaken && !isFuture;

    String buttonText = 'İlacımı Aldım';
    if (isTaken) {
      buttonText = 'Zaten Alındı';
    }

    return SizedBox(
      width: double.infinity,
      height: 64,
      child: ElevatedButton(
        onPressed: canTake
            ? () {
                context.read<MedicineBloc>().add(
                  MarkAsTakenEvent(id: medication.id, date: DateTime.now()),
                );
                context.pop(true);
              }
            : null,
        style: isMissed
            ? AppButtonStyles.dangerElevated(context)
            : AppButtonStyles.successElevated(context),
        child: Text(
          buttonText,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: canTake
                ? (isMissed
                      ? Theme.of(context).appColors.onDanger
                      : Theme.of(context).appColors.onSuccess)
                : Theme.of(
                    context,
                  ).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
  }

  Widget _buildCaregiverButtons(BuildContext context) {
    return Row(
      children: [
        if (medication.medicineId.isNotEmpty) ...[
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final state = context.read<MedicineBloc>().state;
                  final patientId = state is MedicineLoaded
                      ? state.patientId ?? ''
                      : '';

                  final result = await context.pushNamed<bool>(
                    'caregiver_medication_form',
                    queryParameters: {
                      'id': medication.medicineId,
                      'patientId': patientId,
                      'date': selectedDate.toIso8601String(),
                    },
                  );
                  if (result == true && context.mounted) {
                    context.pop(true);
                  }
                },
                icon: const Icon(Icons.edit, size: 20),
                label: const Text('Düzenle'),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: 1,
          child: SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () {
                _showDeleteConfirmation(context);
              },
              icon: const Icon(Icons.delete_outline, size: 20),
              label: const Text('Sil'),
              style: AppButtonStyles.destructiveOutlined(context),
            ),
          ),
        ),
      ],
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    final bloc = context.read<MedicineBloc>();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('İlacı Sil'),
        content: const Text(
          'Bu ilacı (ve planlamasını) silmek istediğinize emin misiniz?',
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: AppButtonStyles.mediumOutlined(
                    context,
                    borderRadius: AppRadius.lg,
                  ),
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('İptal', maxLines: 1, softWrap: false),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    // Delete schedule by using medicineId
                    final idToDelete = medication.medicineId.isNotEmpty
                        ? medication.medicineId
                        : medication.id;
                    bloc.add(DeleteMedicineEvent(idToDelete));
                    Navigator.pop(dialogContext);
                  },
                  style: AppButtonStyles.mediumElevated(
                    context,
                    backgroundColor: Theme.of(context).appColors.danger,
                    foregroundColor: Theme.of(context).appColors.onDanger,
                    borderRadius: AppRadius.lg,
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Sil', maxLines: 1, softWrap: false),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
