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

    final isPending = medication.status == 0;
    final isTaken = medication.status == 1;
    final isMissed = medication.status == 2;

    if (!isToday && !isMissed) {
      return const SizedBox.shrink();
    }

    final canTake = (isPending || isMissed) && !isFuture;

    String buttonText = 'İlacımı Aldım';
    if (isTaken) {
      buttonText = 'Zaten Alındı';
    } else if (isFuture) {
      buttonText = 'İlaç Saati Gelmedi';
    }

    return SizedBox(
      width: double.infinity,
      height: 64, // Large, accessible button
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
            : null,
        child: Text(
          buttonText,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: canTake
                ? (isMissed
                      ? Theme.of(context).appColors.onDanger
                      : Theme.of(context).colorScheme.onPrimary)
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              // Delete schedule by using medicineId
              final idToDelete = medication.medicineId.isNotEmpty
                  ? medication.medicineId
                  : medication.id;
              bloc.add(DeleteMedicineEvent(idToDelete));
              Navigator.pop(dialogContext);
            },
            style: AppButtonStyles.dangerElevated(context),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }
}
