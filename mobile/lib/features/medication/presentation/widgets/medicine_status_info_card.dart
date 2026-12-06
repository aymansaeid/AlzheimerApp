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
    final isMissed = medication.status == 2;
    final isTaken = medication.status == 1;

    final scheduledLocal = medication.scheduledAt.toLocal();
    final takenLocal = medication.takenAt?.toLocal();
    final scheduledMinute = DateTime(
      scheduledLocal.year,
      scheduledLocal.month,
      scheduledLocal.day,
      scheduledLocal.hour,
      scheduledLocal.minute,
    );
    final takenMinute = takenLocal != null
        ? DateTime(
            takenLocal.year,
            takenLocal.month,
            takenLocal.day,
            takenLocal.hour,
            takenLocal.minute,
          )
        : null;

    final isTakenLate = !isPatient &&
        isTaken &&
        takenMinute != null &&
        takenMinute.isAfter(scheduledMinute);

    String? lateText;
    if (isTakenLate) {
      final diff = takenMinute.difference(scheduledMinute);
      final hours = diff.inHours;
      final minutes = diff.inMinutes % 60;
      if (hours > 0) {
        lateText = minutes > 0 ? '$hours saat $minutes dk' : '$hours saat';
      } else {
        lateText = '$minutes dk';
      }
    }

    final theme = Theme.of(context);
    final appColors = theme.appColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isMissed
            ? appColors.dangerContainer
            : isTakenLate
                ? appColors.warningContainer
                : theme.colorScheme.surface,
        borderRadius: AppRadius.xl,
        border: Border.all(
          color: isMissed
              ? appColors.dangerBorder
              : isTakenLate
                  ? appColors.warningBorder
                  : theme.colorScheme.outlineVariant,
          width: (isMissed || isTakenLate) ? 1.5 : 1,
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
                    : isTakenLate
                        ? Icons.schedule
                        : Icons.info_outline,
                color: isMissed
                    ? appColors.danger
                    : isTakenLate
                        ? appColors.warning
                        : theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                isMissed ? 'Kaçırılan İlaç' : 'Durum Bilgisi',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: isMissed
                      ? appColors.onDangerContainer
                      : isTakenLate
                          ? appColors.onWarningContainer
                          : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            medication.status == 0
                ? (isFuture
                    ? (isPatient
                        ? 'İlaç saati henüz gelmemiştir. İlaç saati geldiğinde bu butonu kullanabilirsiniz.'
                        : 'İlaç saati henüz gelmemiştir.')
                    : (isPatient
                        ? 'İlaç henüz alınmadı. Alındı olarak işaretlemek için aşağıdaki butonu kullanabilirsiniz.'
                        : 'İlaç henüz alınmadı.'))
                : isTaken
                ? 'İlaç alındı. Alınma zamanı: ${takenLocal != null ? DateFormat('HH:mm').format(takenLocal) : '-'}'
                : (isPatient
                    ? 'Bu ilacı kaçırdınız. Eğer ilacınızı aldıysanız aşağıdaki butonu kullanarak alındı olarak işaretleyebilirsiniz.'
                    : 'İlaç saati geçirildi (Kaçırıldı).'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isMissed
                  ? appColors.onDangerContainer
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
