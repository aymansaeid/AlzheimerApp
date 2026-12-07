import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class MedicationProgressBadge extends StatelessWidget {
  final int takenCount;
  final int totalCount;
  final bool allTaken;

  const MedicationProgressBadge({
    super.key,
    required this.takenCount,
    required this.totalCount,
    required this.allTaken,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor = allTaken
        ? theme.appColors.success
        : theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.12),
        borderRadius: AppRadius.full,
      ),
      child: Text(
        '$takenCount / $totalCount alındı',
        style: AppTextStyles.badgeLabel(context, color: accentColor),
      ),
    );
  }
}
