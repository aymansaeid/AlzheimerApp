import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/medicine_log.dart';

class MedicineDailySummaryStrip extends StatelessWidget {
  final List<MedicineLog> medicines;

  const MedicineDailySummaryStrip({super.key, required this.medicines});

  @override
  Widget build(BuildContext context) {
    final total = medicines.length;
    final taken = medicines.where((m) => m.status == 1).length;
    final missed = medicines.where((m) => m.status == 2).length;
    final progress = total > 0 ? (taken / total).clamp(0.0, 1.0) : 0.0;
    final isCompleted = total > 0 && taken >= total;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: AppCardStyles.surfaceShape(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _headerRow(
                context,
                taken: taken,
                total: total,
                missed: missed,
                progress: progress,
                isCompleted: isCompleted,
              ),
              const SizedBox(height: AppSpacing.sm),
              _progressBar(
                context,
                progress: progress,
                isCompleted: isCompleted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerRow(
    BuildContext context, {
    required int taken,
    required int total,
    required int missed,
    required double progress,
    required bool isCompleted,
  }) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            '$taken / $total alındı',
            style: AppTextStyles.cardTitle(context),
          ),
        ),
        if (missed > 0) ...[
          _missedBadge(context, missed),
          const SizedBox(width: AppSpacing.sm),
        ],
        Text(
          '%${(progress * 100).toInt()}',
          style: AppTextStyles.badgeLabel(
            context,
            color: isCompleted
                ? theme.appColors.success
                : theme.colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _missedBadge(BuildContext context, int missed) {
    final danger = Theme.of(context).appColors.danger;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: danger.withValues(alpha: 0.12),
        borderRadius: AppRadius.full,
      ),
      child: Text(
        '$missed kaçırıldı',
        style: AppTextStyles.badgeLabel(context, color: danger),
      ),
    );
  }

  Widget _progressBar(
    BuildContext context, {
    required double progress,
    required bool isCompleted,
  }) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: AppRadius.full,
      child: LinearProgressIndicator(
        value: progress,
        minHeight: 6,
        backgroundColor: theme.colorScheme.primaryContainer.withValues(
          alpha: 0.6,
        ),
        valueColor: AlwaysStoppedAnimation<Color>(
          isCompleted ? theme.appColors.success : theme.colorScheme.primary,
        ),
      ),
    );
  }
}
