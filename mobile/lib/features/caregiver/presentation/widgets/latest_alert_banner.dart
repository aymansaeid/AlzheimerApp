import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../notifications/domain/entities/alert_entity.dart';

class LatestAlertBanner extends StatelessWidget {
  final AlertEntity alert;
  final VoidCallback onTap;

  const LatestAlertBanner({
    super.key,
    required this.alert,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visual = _resolveVisual(alert.alertType, theme);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Color.alphaBlend(
        visual.color.withValues(alpha: 0.08),
        theme.colorScheme.surface,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: visual.color.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: visual.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  visual.icon,
                  color: visual.color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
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
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTimestamp(alert.sentAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      alert.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: visual.color,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  _AlertBannerVisual _resolveVisual(int alertType, ThemeData theme) {
    switch (alertType) {
      case 0:
        return _AlertBannerVisual(
          icon: Icons.location_off_rounded,
          color: theme.colorScheme.error,
          label: 'Güvenli Bölge İhlali',
        );
      case 2:
        return _AlertBannerVisual(
          icon: Icons.medication_rounded,
          color: theme.appColors.warning,
          label: 'İlaç Kaçırıldı',
        );
      case 3:
        return _AlertBannerVisual(
          icon: Icons.sos_rounded,
          color: theme.colorScheme.error,
          label: 'Acil Durum (SOS)',
        );
      case 5:
        return _AlertBannerVisual(
          icon: Icons.location_disabled_rounded,
          color: theme.appColors.warning,
          label: 'Konum Alınamıyor',
        );
      default:
        return _AlertBannerVisual(
          icon: Icons.notifications_active_rounded,
          color: theme.colorScheme.primary,
          label: 'Yeni Bildirim',
        );
    }
  }

  String _formatTimestamp(DateTime dateTime) {
    final local = dateTime.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inSeconds < 60 && !diff.isNegative) {
      return 'Az önce';
    }
    if (diff.inMinutes < 60 && !diff.isNegative) {
      return '${diff.inMinutes} dk önce';
    }
    if (diff.inHours < 24 && !diff.isNegative) {
      return '${diff.inHours} sa önce';
    }
    return DateFormat('dd.MM HH:mm').format(local);
  }
}

class _AlertBannerVisual {
  final IconData icon;
  final Color color;
  final String label;

  const _AlertBannerVisual({
    required this.icon,
    required this.color,
    required this.label,
  });
}
