import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:mobile/core/theme/app_theme.dart';
import '../../domain/entities/medicine_log.dart';

class MedicineStatusInfoCard extends StatelessWidget {
  final MedicineLog medication;
  final bool isFuture;
  final bool isPatient;

  const MedicineStatusInfoCard({
    super.key,
    required this.medication,
    required this.isFuture,
    required this.isPatient,
  });

  @override
  Widget build(BuildContext context) {
    final isMissed = medication.isMissed;
    final isTaken = medication.isTaken;
    final isDelayed = medication.isDelayed;
    final isTakenLate = medication.isTakenLate;
    final isWarningState = isDelayed || isTakenLate;
    final takenLocal = medication.takenAt?.toLocal();
    final lateText = medication.lateDurationText;

    final theme = Theme.of(context);
    final appColors = theme.appColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isMissed
            ? appColors.dangerContainer
            : isWarningState
            ? appColors.warningContainer
            : theme.colorScheme.surface,
        borderRadius: AppRadius.xl,
        border: Border.all(
          color: isMissed
              ? appColors.dangerBorder
              : isWarningState
              ? appColors.warningBorder
              : theme.colorScheme.outlineVariant,
          width: (isMissed || isWarningState) ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isMissed
                    ? Icons.error_outline
                    : isWarningState
                    ? Icons.schedule_rounded
                    : Icons.info_outline,
                color: isMissed
                    ? appColors.danger
                    : isWarningState
                    ? appColors.warning
                    : theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                isMissed
                    ? 'Kaçırılan İlaç'
                    : isDelayed
                    ? 'İlaç Saati Geçti'
                    : isTakenLate
                    ? 'Geç Alınan İlaç'
                    : 'Durum Bilgisi',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: isMissed
                      ? appColors.onDangerContainer
                      : isWarningState
                      ? appColors.onWarningContainer
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            medication.isPending
                ? (isFuture
                    ? (isPatient
                        ? 'İlaç saati henüz gelmemiştir. İlaç saati geldiğinde bu butonu kullanabilirsiniz.'
                        : 'İlaç saati henüz gelmemiştir.')
                    : (isPatient
                        ? 'İlaç henüz alınmadı. Alındı olarak işaretlemek için aşağıdaki butonu kullanabilirsiniz.'
                        : 'İlaç henüz alınmadı.'))
                : isTaken
                ? 'İlaç alındı. Alınma zamanı: ${takenLocal != null ? DateFormat('HH:mm').format(takenLocal) : '-'}'
                : isDelayed
                ? (isPatient
                    ? 'İlacınızın saati geçti. Aldıysanız aşağıdaki butonu kullanarak alındı olarak işaretleyebilirsiniz.'
                    : 'İlacın saati geçti, henüz alınmadı.')
                : (isPatient
                    ? 'Bu ilacı kaçırdınız. Eğer ilacınızı aldıysanız aşağıdaki butonu kullanarak alındı olarak işaretleyebilirsiniz.'
                    : 'İlaç saati geçirildi (Kaçırıldı).'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isMissed
                  ? appColors.onDangerContainer
                  : isWarningState
                  ? appColors.onWarningContainer
                  : theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          if (isTakenLate && lateText != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: appColors.warning.withValues(alpha: 0.14),
                borderRadius: AppRadius.md,
                border: Border.all(color: appColors.warningBorder),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: appColors.onWarningContainer,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'İlaç planlanan saatten $lateText geç alındı.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: appColors.onWarningContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
