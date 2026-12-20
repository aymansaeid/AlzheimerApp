import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class EmptyMedicationsCard extends StatelessWidget {
  final bool hasScheduledToday;
  final ThemeData theme;

  const EmptyMedicationsCard({
    super.key,
    required this.hasScheduledToday,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: hasScheduledToday
          ? theme.appColors.successContainer
          : theme.colorScheme.surfaceContainerLow,
      shape: AppCardStyles.surfaceShape(
        context,
        borderColor: hasScheduledToday ? theme.appColors.successBorder : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(
              hasScheduledToday
                  ? Icons.check_circle_rounded
                  : Icons.event_available_rounded,
              color: hasScheduledToday
                  ? theme.appColors.success
                  : theme.colorScheme.onSurfaceVariant,
              size: 24,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                hasScheduledToday
                    ? 'Bugünkü tüm ilaçlarınızı aldınız.'
                    : 'Bugün için planlanmış ilaç yok.',
                style: AppTextStyles.cardTitle(
                  context,
                  color: hasScheduledToday
                      ? theme.appColors.onSuccessContainer
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
