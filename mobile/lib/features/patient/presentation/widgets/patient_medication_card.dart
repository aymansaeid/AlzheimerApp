import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class PatientMedicationCard extends StatelessWidget {
  final String name;
  final String time;
  final String? dosage;
  final String? instructions;
  final bool isTaken;
  final bool isMissed;
  final bool isFuture;
  final VoidCallback? onTap;
  final VoidCallback? onMarkAsTaken;

  const PatientMedicationCard({
    super.key,
    required this.name,
    required this.time,
    this.dosage,
    this.instructions,
    required this.isTaken,
    this.isMissed = false,
    required this.isFuture,
    this.onTap,
    this.onMarkAsTaken,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;
    final showMissed = isMissed && !isTaken;

    final Color cardColor = showMissed
        ? appColors.dangerContainer
        : isFuture && !isTaken
        ? colorScheme.surfaceContainerLow
        : colorScheme.surface;

    final Color? borderColor = showMissed ? appColors.dangerBorder : null;

    final Color pillBgColor = showMissed
        ? appColors.danger.withValues(alpha: 0.16)
        : isFuture && !isTaken
        ? colorScheme.surfaceContainerHighest
        : colorScheme.primaryContainer.withValues(alpha: 0.75);

    final Color pillFgColor = showMissed
        ? appColors.danger
        : isFuture && !isTaken
        ? colorScheme.onSurfaceVariant
        : colorScheme.primary;

    final Color titleColor = showMissed
        ? appColors.onDangerContainer
        : colorScheme.onSurface;

    final trimmedDosage = dosage?.trim() ?? '';
    final trimmedInstructions = instructions?.trim() ?? '';
    final subtitleParts = <String>[
      if (trimmedDosage.isNotEmpty) trimmedDosage,
      if (trimmedInstructions.isNotEmpty) trimmedInstructions,
    ];
    final subtitleText = subtitleParts.join(' • ');

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: cardColor,
      shape: AppCardStyles.surfaceShape(
        context,
        borderColor: borderColor,
        borderWidth: showMissed ? 1.5 : 1.0,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.xl,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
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
                      showMissed
                          ? Icons.warning_amber_rounded
                          : Icons.medication_rounded,
                      color: pillFgColor,
                      size: 22,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      time,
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
                      name,
                      softWrap: true,
                      style: AppTextStyles.cardTitle(
                        context,
                        color: titleColor,
                      ),
                    ),
                    if (subtitleText.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        subtitleText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardSubtitle(
                          context,
                          color: showMissed ? appColors.danger : null,
                        ),
                      ),
                    ],
                    if (showMissed) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: appColors.danger.withValues(alpha: 0.14),
                          borderRadius: AppRadius.full,
                        ),
                        child: Text(
                          'Kaçırıldı',
                          style: AppTextStyles.badgeLabel(
                            context,
                            color: appColors.onDangerContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (isTaken)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: appColors.success,
                    borderRadius: AppRadius.md,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: appColors.onSuccess,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Alındı',
                        style: AppTextStyles.badgeLabel(
                          context,
                          color: appColors.onSuccess,
                        ),
                      ),
                    ],
                  ),
                )
              else if (isFuture)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: AppRadius.full,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Saati gelmedi',
                        style: AppTextStyles.badgeLabel(
                          context,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ElevatedButton(
                  onPressed: onMarkAsTaken,
                  style: AppButtonStyles.patientActionElevated(
                    context,
                    backgroundColor: showMissed
                        ? appColors.danger
                        : colorScheme.primary,
                    foregroundColor: showMissed
                        ? appColors.onDanger
                        : colorScheme.onPrimary,
                  ),
                  child: const Text('Aldım'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
