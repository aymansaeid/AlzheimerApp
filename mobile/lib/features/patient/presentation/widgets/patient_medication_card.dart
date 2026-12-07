import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';

class PatientMedicationCard extends StatelessWidget {
  final String name;
  final String time;
  final bool isTaken;
  final bool isMissed;
  final bool isFuture;
  final VoidCallback? onTap;
  final VoidCallback? onMarkAsTaken;

  const PatientMedicationCard({
    super.key,
    required this.name,
    required this.time,
    required this.isTaken,
    this.isMissed = false,
    required this.isFuture,
    this.onTap,
    this.onMarkAsTaken,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.appColors;
    final showMissed = isMissed && !isTaken;

    final Color cardColor = showMissed
        ? appColors.dangerContainer
        : isFuture && !isTaken
            ? theme.colorScheme.surfaceContainerLow
            : theme.colorScheme.primaryContainer.withValues(alpha: 0.4);

    final BorderSide? borderSide = showMissed
        ? BorderSide(color: appColors.dangerBorder, width: 1.5)
        : null;

    final Color iconBgColor = showMissed
        ? appColors.danger
        : isFuture && !isTaken
            ? theme.colorScheme.surfaceContainerHighest
            : theme.colorScheme.primary;

    final Color titleColor = showMissed
        ? appColors.onDangerContainer
        : isFuture && !isTaken
            ? theme.colorScheme.onSurfaceVariant
            : theme.colorScheme.primary;

    return AppCard(
      onTap: onTap,
      color: cardColor,
      borderSide: borderSide,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: showMissed
                  ? Icon(
                      Icons.warning_amber_rounded,
                      color: appColors.onDanger,
                      size: 24,
                    )
                  : Text(
                      '💊',
                      style: theme.textTheme.titleLarge,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  softWrap: true,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: titleColor,
                    fontWeight: showMissed ? FontWeight.bold : null,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      time,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: showMissed ? appColors.danger : null,
                        fontWeight: showMissed ? FontWeight.w600 : null,
                      ),
                    ),
                    if (showMissed) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: appColors.danger.withValues(alpha: 0.14),
                          borderRadius: AppRadius.sm,
                        ),
                        child: Text(
                          'Kaçırıldı',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: appColors.onDangerContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          isTaken
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check,
                        size: 18,
                        color: theme.colorScheme.onPrimary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Alındı',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                )
              : ElevatedButton(
                  onPressed: isFuture ? null : onMarkAsTaken,
                  style: AppButtonStyles.compactElevated(
                    context,
                    backgroundColor:
                        showMissed ? appColors.danger : theme.colorScheme.primary,
                    foregroundColor:
                        showMissed ? appColors.onDanger : theme.colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    minimumSize: const Size(0, 48),
                    borderRadius: AppRadius.md,
                  ),
                  child: Text(isFuture ? 'Bekleniyor' : 'Alındı'),
                ),
        ],
      ),
    );
  }
}
