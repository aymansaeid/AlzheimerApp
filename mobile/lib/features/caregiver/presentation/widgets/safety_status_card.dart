import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/dashboard_summary.dart';

class SafetyStatusCard extends StatelessWidget {
  final PatientZoneStatus? zoneStatus;
  final bool hasLocationData;
  final DateTime? lastSeenAt;
  final int? batteryLevel;
  final bool? isCharging;
  final String patientName;
  final VoidCallback? onTap;

  const SafetyStatusCard({
    super.key,
    this.zoneStatus,
    this.hasLocationData = false,
    this.lastSeenAt,
    this.batteryLevel,
    this.isCharging,
    required this.patientName,
    this.onTap,
  });

  String _formatLastSeen(DateTime dateTime) {
    final local = dateTime.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inSeconds < 60 && !diff.isNegative) {
      return 'Az önce';
    }
    if (diff.inMinutes < 60 && !diff.isNegative) {
      return '${diff.inMinutes} dk önce';
    }
    if (diff.inHours < 24 && !diff.isNegative) {
      return '${diff.inHours} saat önce';
    }
    return DateFormat('dd.MM HH:mm').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.appColors;

    final Color bgColor;
    final Color accentColor;
    final Color borderColor;
    final IconData statusIcon;
    final String statusText;

    if (!hasLocationData) {
      bgColor = appColors.warningContainer;
      accentColor = appColors.warning;
      borderColor = appColors.warningBorder;
      statusIcon = Icons.location_searching_rounded;
      statusText = '$patientName için henüz konum verisi alınmadı.';
    } else if (zoneStatus == PatientZoneStatus.noSafeZone) {
      bgColor = appColors.warningContainer;
      accentColor = appColors.warning;
      borderColor = appColors.warningBorder;
      statusIcon = Icons.add_location_alt_outlined;
      statusText = '$patientName için güvenli bölge tanımlı değil.';
    } else if (zoneStatus == PatientZoneStatus.outsideSafeZone) {
      bgColor = appColors.dangerContainer;
      accentColor = appColors.danger;
      borderColor = appColors.dangerBorder;
      statusIcon = Icons.warning_amber_rounded;
      statusText = '$patientName güvenli bölge dışında!';
    } else {
      bgColor = appColors.successContainer;
      accentColor = appColors.success;
      borderColor = appColors.successBorder;
      statusIcon = Icons.verified_user_rounded;
      statusText = '$patientName güvenli bölgede.';
    }

    final battery = batteryLevel;
    final charging = isCharging == true;
    final bool isLowBattery = battery != null && battery < 20;

    final String batteryLabel = battery == null
        ? 'Pil: —'
        : charging
        ? 'Pil: %$battery (Şarj oluyor)'
        : 'Pil: %$battery';

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  statusIcon,
                  color: accentColor,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Konum ve Güvenli Alan',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              charging
                                  ? Icons.battery_charging_full_rounded
                                  : (isLowBattery
                                        ? Icons.battery_alert_rounded
                                        : Icons.battery_std_rounded),
                              size: 16,
                              color: isLowBattery
                                  ? theme.colorScheme.error
                                  : accentColor.withValues(alpha: 0.8),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              batteryLabel,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: accentColor.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        if (lastSeenAt != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 15,
                                color: accentColor.withValues(alpha: 0.8),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Son: ${_formatLastSeen(lastSeenAt!)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: accentColor.withValues(alpha: 0.85),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: accentColor.withValues(alpha: 0.8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
