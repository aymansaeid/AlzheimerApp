import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/safe_zone_calculator.dart';
import '../../../../core/widgets/app_cached_image.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/patient_entity.dart';
import '../../domain/entities/safe_zone_entity.dart';
import 'map_status_alert_banner.dart';

class PatientQuickActionsBar extends StatelessWidget {
  final PatientEntity selectedPatient;
  final String? focusedSafeZoneId;
  final bool canManageSafeZones;
  final VoidCallback onClose;
  final VoidCallback onAddSafeZone;
  final ValueChanged<SafeZoneEntity> onFocusSafeZone;
  final ValueChanged<SafeZoneEntity> onEditSafeZone;

  const PatientQuickActionsBar({
    super.key,
    required this.selectedPatient,
    this.focusedSafeZoneId,
    this.canManageSafeZones = false,
    required this.onClose,
    required this.onAddSafeZone,
    required this.onFocusSafeZone,
    required this.onEditSafeZone,
  });

  String _getInitials(String fullName) {
    if (fullName.trim().isEmpty) return '?';
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  Widget _buildAvatar(BuildContext context) {
    final theme = Theme.of(context);
    final infoColor = theme.appColors.info;
    final trimmedUrl = selectedPatient.profilePhotoUrl?.trim();
    final hasImage = trimmedUrl != null && trimmedUrl.isNotEmpty;
    const double radius = 22;
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: infoColor.withValues(alpha: 0.15),
      child: Text(
        _getInitials(selectedPatient.name),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: infoColor,
        ),
      ),
    );

    if (!hasImage) return fallback;

    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: ClipOval(
        child: AppCachedImage(
          imageUrl: trimmedUrl,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.15),
          placeholderBuilder: (_) => fallback,
          errorBuilder: (_) => fallback,
        ),
      ),
    );
  }

  Future<void> _callPatient(BuildContext context) async {
    final phone = selectedPatient.phoneNumber?.trim();
    final sanitized = phone?.replaceAll(RegExp(r'[^0-9+]'), '') ?? '';
    if (phone == null || phone.isEmpty || sanitized.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hastaya ait telefon numarası bulunamadı.'),
          ),
        );
      }
      return;
    }

    final uri = Uri(scheme: 'tel', path: sanitized);
    var launched = false;
    try {
      if (await canLaunchUrl(uri)) {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      launched = false;
    }

    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bu cihazda arama başlatılamadı: $phone'),
          action: SnackBarAction(
            label: 'Kopyala',
            onPressed: () => Clipboard.setData(ClipboardData(text: phone)),
          ),
        ),
      );
    }
  }

  Future<bool> _tryLaunchExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  Future<void> _navigateToPatient(BuildContext context) async {
    final loc = selectedPatient.currentLocation;
    if (loc == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hastanın henüz konum bilgisi yok.')),
        );
      }
      return;
    }

    final lat = loc.latitude;
    final lng = loc.longitude;
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;

    final primaryUri = isIOS
        ? Uri.parse('maps://?daddr=$lat,$lng&dirflg=d')
        : Uri.parse(
            'geo:0,0?q=$lat,$lng(${Uri.encodeComponent(selectedPatient.name)})',
          );

    final fallbackUri = isIOS
        ? Uri.parse('https://maps.apple.com/?daddr=$lat,$lng')
        : Uri.parse(
            'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
          );

    if (await _tryLaunchExternal(primaryUri)) return;
    if (await _tryLaunchExternal(fallbackUri)) return;

    if (context.mounted) {
      AppSnackBar.showError(context, 'Yol tarifi açılamadı.');
    }
  }

  String _formatLastUpdated(DateTime dateTime) {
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
    final zones = selectedPatient.safeZones;
    final SafeZoneEntity? focusedZone = focusedSafeZoneId == null
        ? null
        : zones.cast<SafeZoneEntity?>().firstWhere(
            (z) => z?.id == focusedSafeZoneId,
            orElse: () => null,
          );
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;
    final isOut = selectedPatient.isOutOfSafeZone;

    final Color themeColor;
    final Color statusColor;
    final String statusText;

    if (zones.isEmpty) {
      themeColor = appColors.warning;
      statusColor = appColors.warning;
      statusText = 'Güvenli Bölge Tanımsız';
    } else if (isOut) {
      themeColor = appColors.danger;
      statusColor = appColors.danger;
      statusText = '⚠️ Bölge Dışında! • ${zones.length} bölge';
    } else {
      themeColor = appColors.info;
      statusColor = appColors.success;
      statusText = 'Güvenli Bölgede • ${zones.length} bölge';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: AppRadius.xl,
        border: Border.all(
          color: themeColor.withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: appColors.softShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _buildAvatar(context),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedPatient.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Builder(
                      builder: (context) {
                        final updatedAt = selectedPatient.lastUpdatedAt;
                        final isStale = selectedPatient.isLocationStale();
                        final IconData timeIcon;
                        final String timeText;
                        final Color timeColor;

                        if (updatedAt == null) {
                          timeIcon = Icons.location_searching_rounded;
                          timeText = 'Henüz konum alınmadı';
                          timeColor = colorScheme.onSurfaceVariant;
                        } else if (isStale) {
                          timeIcon = Icons.location_disabled_rounded;
                          timeText =
                              '${MapStatusAlertBanner.formatStaleDuration(updatedAt, DateTime.now())} konum alınamıyor';
                          timeColor = appColors.warning;
                        } else {
                          timeIcon = Icons.schedule_rounded;
                          timeText =
                              'Son konum: ${_formatLastUpdated(updatedAt)}';
                          timeColor = colorScheme.onSurfaceVariant;
                        }

                        return Row(
                          children: [
                            Icon(timeIcon, size: 13, color: timeColor),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                timeText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: timeColor,
                                  fontWeight: isStale
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                tooltip: 'Kapat',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.close,
                  size: 22,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (zones.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: canManageSafeZones ? zones.length + 1 : zones.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == zones.length) {
                    return InkWell(
                      onTap: onAddSafeZone,
                      borderRadius: AppRadius.xl,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.onInverseSurface.withValues(
                            alpha: 0.08,
                          ),
                          borderRadius: AppRadius.xl,
                          border: Border.all(
                            color: colorScheme.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Ekle',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final zone = zones[index];
                  final isFocused = zone.id == focusedSafeZoneId;
                  final zoneBorderColor = isOut
                      ? appColors.danger.withValues(alpha: 0.35)
                      : colorScheme.primary.withValues(alpha: 0.28);
                  final zoneIconColor = isOut
                      ? appColors.danger
                      : colorScheme.primary;
                  final zoneOnFocusedColor = isOut
                      ? appColors.onDanger
                      : colorScheme.onPrimary;

                  return InkWell(
                    onTap: () => onFocusSafeZone(zone),
                    borderRadius: AppRadius.xl,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isFocused
                            ? zoneIconColor
                            : zoneIconColor.withValues(alpha: 0.08),
                        borderRadius: AppRadius.xl,
                        border: Border.all(
                          color: isFocused ? zoneIconColor : zoneBorderColor,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.radar,
                            size: 14,
                            color: isFocused
                                ? zoneOnFocusedColor
                                : zoneIconColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${zone.name} • ${SafeZoneCalculator.formatRadius(zone.radiusInMeters)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isFocused
                                  ? zoneOnFocusedColor
                                  : zoneIconColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          const Divider(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: AppButtonStyles.compactOutlined(
                    context,
                    foregroundColor: appColors.success,
                    borderColor: appColors.success.withValues(alpha: 0.4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                  ),
                  onPressed: () => _callPatient(context),
                  icon: const Icon(Icons.phone, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Ara'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: AppButtonStyles.compactOutlined(
                    context,
                    foregroundColor: appColors.info,
                    borderColor: appColors.info.withValues(alpha: 0.4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                  ),
                  onPressed: () => _navigateToPatient(context),
                  icon: const Icon(Icons.directions, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Yol Tarifi'),
                  ),
                ),
              ),
              if (canManageSafeZones) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: AppButtonStyles.compactElevated(
                      context,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                    ),
                    onPressed: focusedZone != null
                        ? () => onEditSafeZone(focusedZone)
                        : onAddSafeZone,
                    icon: Icon(
                      focusedZone != null
                          ? Icons.edit_outlined
                          : Icons.add_location_alt_outlined,
                      size: 18,
                    ),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        focusedZone != null
                            ? 'Düzenle'
                            : (zones.isEmpty ? 'Safe-Zone Ekle' : 'Yeni Bölge'),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
