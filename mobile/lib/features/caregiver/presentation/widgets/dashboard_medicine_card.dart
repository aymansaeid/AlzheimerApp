import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../medication/domain/entities/medicine_log.dart';

class DashboardMedicineCard extends StatelessWidget {
  final int taken;
  final int total;
  final List<MedicineLog> upcomingMeds;
  final VoidCallback onViewAllTap;
  final ValueChanged<MedicineLog> onMedicationTap;

  const DashboardMedicineCard({
    super.key,
    required this.taken,
    required this.total,
    required this.upcomingMeds,
    required this.onViewAllTap,
    required this.onMedicationTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;

    final double progress = total > 0 ? (taken / total).clamp(0.0, 1.0) : 0.0;
    final bool isCompleted = total > 0 && taken >= total;

    final sortedUpcoming = List<MedicineLog>.from(upcomingMeds)
      ..sort(
        (a, b) => a.scheduledAt.toLocal().compareTo(b.scheduledAt.toLocal()),
      );
    final visibleUpcoming = sortedUpcoming.take(2).toList();

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.medication_rounded,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Bugünkü İlaçlar',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (total > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (isCompleted
                                    ? appColors.success
                                    : colorScheme.primary)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$taken / $total',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isCompleted
                                  ? appColors.success
                                  : colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onViewAllTap,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Tümünü Gör'),
                ),
              ],
            ),
            if (total == 0) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: onViewAllTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_available_rounded,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Bugün için planlanmış ilaç yok',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: colorScheme.primaryContainer
                            .withValues(alpha: 0.6),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isCompleted
                              ? appColors.success
                              : colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '%${(progress * 100).toInt()}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isCompleted
                          ? appColors.success
                          : colorScheme.primary,
                    ),
                  ),
                ],
              ),
              if (visibleUpcoming.isNotEmpty) ...[
                const Divider(height: 22),
                for (int i = 0; i < visibleUpcoming.length; i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  _buildUpcomingRow(
                    context,
                    theme,
                    colorScheme,
                    appColors,
                    visibleUpcoming[i],
                  ),
                ],
              ] else if (isCompleted) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: appColors.success,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Bugünkü tüm ilaçlar alındı.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: appColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingRow(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    AppColors appColors,
    MedicineLog med,
  ) {
    final timeLabel = DateFormat('HH:mm').format(med.scheduledAt.toLocal());
    final hasInstructions =
        med.instructions != null && med.instructions!.trim().isNotEmpty;
    final subtitle = hasInstructions
        ? '${med.dosage} • ${med.instructions!.trim()}'
        : med.dosage;

    final (statusLabel, statusColor) = switch (med.status) {
      1 => ('Alındı', appColors.success),
      2 => ('Kaçırıldı', colorScheme.error),
      _ => ('Bekliyor', colorScheme.primary),
    };

    return InkWell(
      onTap: () => onMedicationTap(med),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                timeLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    med.medicineName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle.trim().isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                statusLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
