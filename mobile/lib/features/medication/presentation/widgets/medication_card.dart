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
    final isPending = medication.status == 0;
    final isTaken = medication.status == 1;
    final isMissed = medication.status == 2;

    // Parse scheduled time and convert to local time
    final now = currentDateTime ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final scheduledDay = DateTime(
      scheduledLocal.year,
      scheduledLocal.month,
      scheduledLocal.day,
    );
    final isFuture = scheduledLocal.isAfter(now);
    final isPastDay = scheduledDay.isBefore(todayStart);

    // Role Check via constructor parameter

    final theme = Theme.of(context);
    final appColors = theme.appColors;

    return Card(
      elevation: 1,
      color: isMissed ? appColors.dangerContainer : null,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lg,
        side: isMissed
            ? BorderSide(color: appColors.dangerBorder, width: 1.5)
            : BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lg,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Pill Icon with background
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: isTaken
                          ? appColors.success.withValues(alpha: 0.14)
                          : isMissed
                              ? appColors.danger.withValues(alpha: 0.16)
                              : theme.colorScheme.primary.withValues(
                                  alpha: 0.12,
                                ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isMissed ? Icons.warning_amber_rounded : Icons.medication,
                      color: isTaken
                          ? appColors.success
                          : isMissed
                              ? appColors.danger
                              : theme.colorScheme.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Text Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          medication.medicineName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isMissed
                                ? appColors.onDangerContainer
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          medication.dosage,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isMissed
                                ? appColors.danger
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // Scheduled Time
                  Text(
                    timeStr,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isMissed
                          ? appColors.danger
                          : theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Status Badge or Action Button
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isPending) ...[
                    if (isPatient) ...[
                      if (isPastDay) ...[
                        Expanded(
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: appColors.danger,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Bu ilaç zamanında alınmadı',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: appColors.danger,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      ElevatedButton.icon(
                        onPressed: isFuture ? null : onMarkAsTaken,
                        icon: const Icon(Icons.check, size: 16),
                        label: Text(
                          isFuture ? 'Saati Gelmedi' : 'Alındı Yap',
                        ),
                        style: AppButtonStyles.compactElevated(
                          context,
                          backgroundColor: isPastDay
                              ? appColors.danger
                              : appColors.success,
                          foregroundColor: isPastDay
                              ? appColors.onDanger
                              : appColors.onSuccess,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ] else if (isPastDay)
                      Flexible(
                        child: _buildStatusBadge(
                          theme: theme,
                          icon: Icons.warning_amber_rounded,
                          label: 'Bu ilaç zamanında alınmadı',
                          color: appColors.danger,
                        ),
                      )
                    else
                      _buildStatusBadge(
                        theme: theme,
                        icon: Icons.hourglass_empty,
                        label: 'Bekliyor',
                        color: appColors.warning,
                      ),
                  ] else if (isTaken)
                    _buildStatusBadge(
                      theme: theme,
                      icon: Icons.check_circle,
                      label: 'Alındı',
                      color: appColors.success,
                    )
                  else if (isMissed) ...[
                    if (isPatient) ...[
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: appColors.danger,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'İlaç kaçırıldı',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: appColors.danger,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: isFuture ? null : onMarkAsTaken,
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('Alındı Yap'),
                        style: AppButtonStyles.compactElevated(
                          context,
                          backgroundColor: appColors.danger,
                          foregroundColor: appColors.onDanger,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ] else
                      _buildStatusBadge(
                        theme: theme,
                        icon: Icons.error,
                        label: 'Kaçırıldı',
                        color: appColors.danger,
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
    required ThemeData theme,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: AppRadius.md,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
