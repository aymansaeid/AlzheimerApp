import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/alert_entity.dart';

class AlertListTile extends StatelessWidget {
  final AlertEntity alert;
  final bool isMarkingRead;
  final VoidCallback? onTap;
  final VoidCallback? onMarkAsRead;

  const AlertListTile({
    super.key,
    required this.alert,
    this.isMarkingRead = false,
    this.onTap,
    this.onMarkAsRead,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUnread = !alert.isRead;
    final visual = _resolveVisual(alert.alertType, theme);
    final navigationHint = _resolveNavigationHint(alert);

    final Color backgroundColor = isUnread
        ? theme.colorScheme.primaryContainer.withValues(alpha: 0.25)
        : theme.colorScheme.surface;
    final Color borderColor = isUnread
        ? theme.colorScheme.primary.withValues(alpha: 0.45)
        : theme.colorScheme.outlineVariant;

    return Card(
      elevation: 0,
      color: backgroundColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: isUnread ? 1.5 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: visual.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  visual.icon,
                  color: visual.color,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            visual.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: visual.color,
                              fontWeight: isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isMarkingRead)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else if (isUnread) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Yeni',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            onPressed: onMarkAsRead,
                            tooltip: 'Okundu işaretle',
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            icon: Icon(
                              Icons.mark_email_read_outlined,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ] else
                          Icon(
                            Icons.done_all_rounded,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.55,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      alert.message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: isUnread
                            ? FontWeight.w600
                            : FontWeight.w400,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _formatTimestamp(alert.sentAt),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (navigationHint != null) ...[
                          Text(
                            navigationHint,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _resolveNavigationHint(AlertEntity alert) {
    if (alert.isSafeZoneAlert) return 'Haritada gör';
    if (alert.isMedicationAlert) return 'İlacı gör';
    return null;
  }

  _AlertVisual _resolveVisual(int alertType, ThemeData theme) {
    switch (alertType) {
      case 0:
        return _AlertVisual(
          icon: Icons.location_off_rounded,
          color: theme.colorScheme.error,
          label: 'Güvenli Bölge Uyarısı',
        );
      case 1:
        return _AlertVisual(
          icon: Icons.warning_amber_rounded,
          color: theme.colorScheme.error,
          label: 'Acil Durum Uyarısı',
        );
      case 2:
        return const _AlertVisual(
          icon: Icons.medication_rounded,
          color: Color(0xFFD97706),
          label: 'İlaç Gecikmesi Uyarısı',
        );
      case 3:
        return const _AlertVisual(
          icon: Icons.battery_alert_rounded,
          color: Color(0xFFEA580C),
          label: 'Düşük Pil Uyarısı',
        );
      default:
        return _AlertVisual(
          icon: Icons.notifications_active_rounded,
          color: theme.colorScheme.primary,
          label: 'Sistem Bildirimi',
        );
    }
  }

  String _formatTimestamp(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inSeconds < 60 && !diff.isNegative) {
      return 'Az önce';
    }
    if (diff.inMinutes < 60 && !diff.isNegative) {
      return '${diff.inMinutes} dk önce';
    }
    if (diff.inHours < 24 && !diff.isNegative) {
      return '${diff.inHours} saat önce';
    }
    return DateFormat('dd.MM.yyyy HH:mm').format(dateTime);
  }
}

class _AlertVisual {
  final IconData icon;
  final Color color;
  final String label;

  const _AlertVisual({
    required this.icon,
    required this.color,
    required this.label,
  });
}
