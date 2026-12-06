import 'package:material_ui/material_ui.dart';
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
    final showMissed = isMissed && !isTaken;

    final Color cardColor = showMissed
        ? Colors.red.shade50
        : isFuture && !isTaken
            ? Colors.grey.shade100
            : theme.colorScheme.primaryContainer.withValues(alpha: 0.4);

    final BorderSide? borderSide = showMissed
        ? BorderSide(color: Colors.red.shade400, width: 1.5)
        : null;

    final Color iconBgColor = showMissed
        ? Colors.red.shade600
        : isFuture && !isTaken
            ? Colors.grey.shade500
            : theme.colorScheme.primary;

    final Color titleColor = showMissed
        ? Colors.red.shade900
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
                  ? const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.white,
                      size: 24,
                    )
                  : const Text('💊', style: TextStyle(fontSize: 20)),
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
                        color: showMissed ? Colors.red.shade700 : null,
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
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Kaçırıldı',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade800,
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
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                )
              : ElevatedButton(
                  onPressed: isFuture ? null : onMarkAsTaken,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: showMissed ? Colors.red.shade600 : null,
                    foregroundColor: showMissed ? Colors.white : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    isFuture ? 'Bekleniyor' : 'Alındı',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
