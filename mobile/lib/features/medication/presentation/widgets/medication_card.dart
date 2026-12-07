import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:mobile/core/theme/app_theme.dart';
import '../../domain/entities/medicine_log.dart';

class MedicationCard extends StatelessWidget {
  final MedicineLog medication;
  final VoidCallback onTap;
  final VoidCallback? onMarkAsTaken;
  final bool isPatient;
  final DateTime? currentDateTime;

  const MedicationCard({
    super.key,
    required this.medication,
    required this.onTap,
    this.onMarkAsTaken,
    required this.isPatient,
    this.currentDateTime,
  });

  @override
  Widget build(BuildContext context) {
    final scheduledLocal = medication.scheduledAt.toLocal();
    final timeStr = DateFormat('HH:mm').format(scheduledLocal);
    final isTaken = medication.isTaken;
    final isMissed = medication.isMissed;
    final isDelayed = medication.isDelayed;
    final isTakenLate = medication.isTakenLate;
    final lateText = medication.lateDurationText;

    final now = currentDateTime ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final scheduledDay = DateTime(
      scheduledLocal.year,
      scheduledLocal.month,
      scheduledLocal.day,
    );
    final isFuture = scheduledLocal.isAfter(now);
    final isPastDay = scheduledDay.isBefore(todayStart);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;

    final Color pillBgColor = isTakenLate
        ? appColors.warning.withValues(alpha: 0.16)
        : isTaken
        ? appColors.successContainer
        : isMissed
        ? appColors.danger.withValues(alpha: 0.16)
        : isDelayed
        ? appColors.warningContainer
        : colorScheme.primaryContainer.withValues(alpha: 0.75);

    final Color pillFgColor = isTakenLate
        ? appColors.warning
        : isTaken
        ? appColors.success
        : isMissed
        ? appColors.danger
        : isDelayed
        ? appColors.warning
        : colorScheme.primary;

    final trimmedInstructions = medication.instructions?.trim() ?? '';
    final subtitleText = trimmedInstructions.isNotEmpty
        ? '${medication.dosage} • $trimmedInstructions'
        : medication.dosage;

    return Card(
      elevation: 0,
      color: isMissed
          ? appColors.dangerContainer
          : isTakenLate
          ? appColors.warningContainer
          : colorScheme.surface,
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      shape: AppCardStyles.surfaceShape(
        context,
        borderColor: isMissed
            ? appColors.dangerBorder
            : (isTakenLate || isDelayed)
            ? appColors.warningBorder
            : null,
        borderWidth: (isMissed || isTakenLate || isDelayed) ? 1.5 : 1.0,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.xl,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: pillBgColor,
                      borderRadius: AppRadius.md,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isMissed
                              ? Icons.warning_amber_rounded
                              : (isDelayed || isTakenLate)
                              ? Icons.schedule_rounded
                              : Icons.medication_rounded,
                          color: pillFgColor,
                          size: 20,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          timeStr,
                          style: AppTextStyles.timePill(
                            context,
                            color: pillFgColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          medication.medicineName,
                          style: AppTextStyles.cardTitle(
                            context,
                            color: isMissed
                                ? appColors.onDangerContainer
                                : isTakenLate
                                ? appColors.onWarningContainer
                                : colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          subtitleText,
                          style: AppTextStyles.cardSubtitle(
                            context,
                            color: isMissed
                                ? appColors.danger
                                : isTakenLate
                                ? appColors.onWarningContainer
                                : colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isTaken)
                    if (isTakenLate)
                      Flexible(
                        child: _buildStatusBadge(
                          context: context,
                          icon: Icons.schedule_rounded,
                          label: lateText != null
                              ? 'Geç alındı • $lateText'
                              : 'Geç alındı',
                          color: appColors.warning,
                        ),
                      )
                    else
                      _buildStatusBadge(
                        context: context,
                        icon: Icons.check_circle_rounded,
                        label: 'Alındı',
                        color: appColors.success,
                      )
                  else if (isFuture)
                    _buildStatusBadge(
                      context: context,
                      icon: Icons.schedule_rounded,
                      label: 'Saati gelmedi',
                      color: colorScheme.onSurfaceVariant,
                    )
                  else if (isPatient) ...[
                    if (isMissed || isPastDay || isDelayed) ...[
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              (isMissed || isPastDay)
                                  ? Icons.error_outline_rounded
                                  : Icons.schedule_rounded,
                              color: (isMissed || isPastDay)
                                  ? appColors.danger
                                  : appColors.warning,
                              size: 18,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                isMissed
                                    ? 'İlaç kaçırıldı'
                                    : isPastDay
                                    ? 'Zamanında alınmadı'
                                    : 'İlaç saati geçti',
                                style: AppTextStyles.badgeLabel(
                                  context,
                                  color: (isMissed || isPastDay)
                                      ? appColors.danger
                                      : appColors.warning,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    ElevatedButton.icon(
                      onPressed: onMarkAsTaken,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Aldım'),
                      style: AppButtonStyles.patientActionElevated(
                        context,
                        backgroundColor: (isMissed || isPastDay)
                            ? appColors.danger
                            : appColors.success,
                        foregroundColor: (isMissed || isPastDay)
                            ? appColors.onDanger
                            : appColors.onSuccess,
                      ),
                    ),
                  ] else ...[
                    if (isMissed)
                      _buildStatusBadge(
                        context: context,
                        icon: Icons.error_rounded,
                        label: 'Kaçırıldı',
                        color: appColors.danger,
                      )
                    else if (isPastDay)
                      Flexible(
                        child: _buildStatusBadge(
                          context: context,
                          icon: Icons.warning_amber_rounded,
                          label: 'Zamanında alınmadı',
                          color: appColors.danger,
                        ),
                      )
                    else if (isDelayed)
                      _buildStatusBadge(
                        context: context,
                        icon: Icons.schedule_rounded,
                        label: 'Gecikti',
                        color: appColors.warning,
                      )
                    else
                      _buildStatusBadge(
                        context: context,
                        icon: Icons.schedule_rounded,
                        label: 'Bekliyor',
                        color: appColors.warning,
                      ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
        borderRadius: AppRadius.full,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.badgeLabel(context, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
