import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar_circle.dart';
import '../../../map_viewer/presentation/widgets/map_status_alert_banner.dart';
import '../../domain/entities/dashboard_summary.dart';

class SafetyStatusCard extends StatefulWidget {
  final String patientName;
  final String? profilePhotoUrl;
  final bool showPatientHeader;
  final double? latitude;
  final double? longitude;
  final PatientZoneStatus? zoneStatus;
  final DateTime? lastSeenAt;
  final int? batteryLevel;
  final bool? isCharging;
  final VoidCallback? onTap;
  final bool enableMapTiles;

  const SafetyStatusCard({
    super.key,
    required this.patientName,
    this.profilePhotoUrl,
    this.showPatientHeader = false,
    this.latitude,
    this.longitude,
    this.zoneStatus,
    this.lastSeenAt,
    this.batteryLevel,
    this.isCharging,
    this.onTap,
    this.enableMapTiles = true,
  });

  @override
  State<SafetyStatusCard> createState() => _SafetyStatusCardState();
}

class _SafetyStatusCardState extends State<SafetyStatusCard> {
  static const double _miniMapZoom = 15.2;

  final MapController _mapController = MapController();
  late final NetworkTileProvider _tileProvider;
  bool _isMapReady = false;

  @override
  void initState() {
    super.initState();
    _tileProvider = NetworkTileProvider(
      cachingProvider: BuiltInMapCachingProvider.getOrCreateInstance(
        overrideFreshAge: const Duration(days: 7),
        maxCacheSize: 100 * 1024 * 1024,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant SafetyStatusCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isMapReady &&
        widget.latitude != null &&
        widget.longitude != null &&
        (widget.latitude != oldWidget.latitude ||
            widget.longitude != oldWidget.longitude)) {
      try {
        _mapController.move(
          LatLng(widget.latitude!, widget.longitude!),
          _miniMapZoom,
        );
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    unawaited(_tileProvider.dispose());
    _mapController.dispose();
    super.dispose();
  }

  String _getInitials(String fullName) {
    if (fullName.trim().isEmpty) return '?';
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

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
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;
    final hasLocationData =
        widget.latitude != null && widget.longitude != null;

    final Color badgeBgColor;
    final Color accentColor;
    final Color borderColor;
    final IconData statusIcon;
    final String shortBadgeText;
    final String statusText;

    if (!hasLocationData) {
      badgeBgColor = appColors.warningContainer;
      accentColor = appColors.warning;
      borderColor = appColors.warningBorder;
      statusIcon = Icons.location_searching_rounded;
      shortBadgeText = 'Konum Bekleniyor';
      statusText = '${widget.patientName} için henüz konum verisi alınmadı.';
    } else if (widget.zoneStatus == PatientZoneStatus.noSafeZone) {
      badgeBgColor = appColors.warningContainer;
      accentColor = appColors.warning;
      borderColor = appColors.warningBorder;
      statusIcon = Icons.add_location_alt_outlined;
      shortBadgeText = 'Güvenli Bölge Tanımsız';
      statusText = '${widget.patientName} için güvenli bölge tanımlı değil.';
    } else if (widget.zoneStatus == PatientZoneStatus.outsideSafeZone) {
      badgeBgColor = appColors.dangerContainer;
      accentColor = appColors.danger;
      borderColor = appColors.dangerBorder;
      statusIcon = Icons.warning_amber_rounded;
      shortBadgeText = 'Bölge Dışında!';
      statusText = '${widget.patientName} güvenli bölge dışında!';
    } else {
      badgeBgColor = appColors.successContainer;
      accentColor = appColors.success;
      borderColor = appColors.successBorder;
      statusIcon = Icons.verified_user_rounded;
      shortBadgeText = 'Güvenli Bölgede';
      statusText = '${widget.patientName} güvenli bölgede.';
    }

    final now = DateTime.now();
    final lastSeen = widget.lastSeenAt;
    final isStale =
        lastSeen != null &&
        !now.difference(lastSeen).isNegative &&
        now.difference(lastSeen) >= const Duration(hours: 1);

    final battery = widget.batteryLevel;
    final charging = widget.isCharging == true;
    final bool isLowBattery = battery != null && battery < 20;

    final String batteryLabel = battery == null
        ? 'Pil: —'
        : charging
        ? '%$battery (Şarj)'
        : '%$battery';

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: borderColor.withValues(alpha: 0.75),
          width: 1.5,
        ),
      ),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasLocationData)
              _buildMiniMapPreview(
                context: context,
                theme: theme,
                colorScheme: colorScheme,
                appColors: appColors,
                center: LatLng(widget.latitude!, widget.longitude!),
                accentColor: accentColor,
                badgeBgColor: badgeBgColor,
                statusIcon: statusIcon,
                shortBadgeText: shortBadgeText,
              )
            else
              _buildEmptyLocationHeader(
                theme: theme,
                appColors: appColors,
                accentColor: accentColor,
                statusText: statusText,
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.showPatientHeader) ...[
                    Row(
                      children: [
                        AvatarCircle(
                          initials: _getInitials(widget.patientName),
                          size: 32,
                          imageUrl: widget.profilePhotoUrl,
                          backgroundColor: accentColor.withValues(alpha: 0.14),
                          textStyle: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.patientName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (hasLocationData) ...[
                    Text(
                      statusText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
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
                                ? colorScheme.error
                                : colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            batteryLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isLowBattery
                                  ? colorScheme.error
                                  : colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (lastSeen != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isStale
                                  ? Icons.location_disabled_rounded
                                  : Icons.schedule_rounded,
                              size: 15,
                              color: isStale
                                  ? appColors.warning
                                  : colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isStale
                                  ? '${MapStatusAlertBanner.formatStaleDuration(lastSeen, now)} konum alınamıyor'
                                  : 'Son: ${_formatLastSeen(lastSeen)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isStale
                                    ? appColors.warning
                                    : colorScheme.onSurfaceVariant,
                                fontWeight: isStale
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniMapPreview({
    required BuildContext context,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppColors appColors,
    required LatLng center,
    required Color accentColor,
    required Color badgeBgColor,
    required IconData statusIcon,
    required String shortBadgeText,
  }) {
    return SizedBox(
      height: 152,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: _miniMapZoom,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
                backgroundColor: colorScheme.surfaceContainerLow,
                onMapReady: () {
                  _isMapReady = true;
                },
              ),
              children: [
                if (widget.enableMapTiles)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.alzcare.mobile',
                    tileProvider: _tileProvider,
                    keepBuffer: 0,
                    panBuffer: 0,
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: center,
                      width: 52,
                      height: 58,
                      alignment: Alignment.topCenter,
                      child: _MiniMapPatientPin(
                        initials: _getInitials(widget.patientName),
                        photoUrl: widget.profilePhotoUrl,
                        accentColor: accentColor,
                        shadowColor: appColors.softShadow,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 44,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.25),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: badgeBgColor.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: accentColor.withValues(alpha: 0.45)),
                boxShadow: [
                  BoxShadow(
                    color: appColors.softShadow,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 14, color: accentColor),
                  const SizedBox(width: 5),
                  Text(
                    shortBadgeText,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorScheme.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: appColors.softShadow,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Haritada Aç',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 13,
                    color: colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyLocationHeader({
    required ThemeData theme,
    required AppColors appColors,
    required Color accentColor,
    required String statusText,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      color: appColors.warningContainer.withValues(alpha: 0.65),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.location_searching_rounded,
              color: accentColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              statusText,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.open_in_new_rounded,
            size: 18,
            color: accentColor,
          ),
        ],
      ),
    );
  }
}

class _MiniMapPatientPin extends StatelessWidget {
  final String initials;
  final String? photoUrl;
  final Color accentColor;
  final Color shadowColor;

  const _MiniMapPatientPin({
    required this.initials,
    required this.photoUrl,
    required this.accentColor,
    required this.shadowColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: accentColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: AvatarCircle(
            initials: initials,
            size: 38,
            imageUrl: photoUrl,
            backgroundColor: theme.colorScheme.surface,
            textStyle: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: accentColor,
            ),
          ),
        ),
        CustomPaint(
          size: const Size(12, 7),
          painter: _PinPointerPainter(accentColor),
        ),
      ],
    );
  }
}

class _PinPointerPainter extends CustomPainter {
  final Color color;

  const _PinPointerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PinPointerPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
