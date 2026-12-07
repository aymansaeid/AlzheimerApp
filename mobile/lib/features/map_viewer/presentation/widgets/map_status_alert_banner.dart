import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/patient_entity.dart';

enum MapStatusAlertSeverity { danger, warning }

class MapStatusAlertItem {
  final MapStatusAlertSeverity severity;
  final IconData icon;
  final String message;
  final PatientEntity? targetPatient;

  const MapStatusAlertItem({
    required this.severity,
    required this.icon,
    required this.message,
    this.targetPatient,
  });
}

class MapStatusAlertBanner extends StatelessWidget {
  final List<PatientEntity> patients;
  final PatientEntity? selectedPatient;
  final ValueChanged<PatientEntity>? onAlertTap;
  final DateTime? now;

  const MapStatusAlertBanner({
    super.key,
    required this.patients,
    this.selectedPatient,
    this.onAlertTap,
    this.now,
  });

  static String formatStaleDuration(DateTime lastUpdatedAt, DateTime now) {
    final diff = now.difference(lastUpdatedAt);
    if (diff.inDays >= 1) {
      return '${diff.inDays} gündür';
    }
    if (diff.inHours >= 1) {
      return '${diff.inHours} saattir';
    }
    return '1 saatten uzun süredir';
  }

  static List<MapStatusAlertItem> resolveAlerts({
    required List<PatientEntity> patients,
    PatientEntity? selectedPatient,
    DateTime? now,
  }) {
    if (selectedPatient != null) {
      return const <MapStatusAlertItem>[];
    }

    final effectiveNow = now ?? DateTime.now();

    final outsidePatients = patients.where((p) => p.isOutOfSafeZone).toList();
    if (outsidePatients.isNotEmpty) {
      return [
        MapStatusAlertItem(
          severity: MapStatusAlertSeverity.danger,
          icon: Icons.warning_amber_rounded,
          message: outsidePatients.length == 1
              ? '${outsidePatients.first.name} güvenli bölge dışında!'
              : '${outsidePatients.length} hastanız güvenli bölge dışında!',
          targetPatient: outsidePatients.first,
        ),
      ];
    }

    final stalePatients = patients
        .where((p) => p.isLocationStale(effectiveNow))
        .toList();
    if (stalePatients.isNotEmpty) {
      final message = stalePatients.length == 1
          ? '${stalePatients.first.name} • ${formatStaleDuration(stalePatients.first.lastUpdatedAt!, effectiveNow)} konum alınamıyor'
          : '${stalePatients.length} hastadan 1 saatten uzun süredir konum alınamıyor';
      return [
        MapStatusAlertItem(
          severity: MapStatusAlertSeverity.warning,
          icon: Icons.location_disabled_rounded,
          message: message,
          targetPatient: stalePatients.first,
        ),
      ];
    }

    final missingZonePatients = patients.where((p) => !p.hasSafeZones).toList();
    if (missingZonePatients.isNotEmpty) {
      return [
        MapStatusAlertItem(
          severity: MapStatusAlertSeverity.warning,
          icon: Icons.warning_amber_rounded,
          message: missingZonePatients.length == 1
              ? '${missingZonePatients.first.name} için güvenli bölge tanımlanmamış'
              : '${missingZonePatients.length} hastanız için güvenli bölge eksik',
          targetPatient: missingZonePatients.first,
        ),
      ];
    }

    return const <MapStatusAlertItem>[];
  }

  @override
  Widget build(BuildContext context) {
    final alerts = resolveAlerts(
      patients: patients,
      selectedPatient: selectedPatient,
      now: now,
    );
    if (alerts.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final appColors = theme.appColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < alerts.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          _buildCard(context, theme, appColors, alerts[i]),
        ],
      ],
    );
  }

  Widget _buildCard(
    BuildContext context,
    ThemeData theme,
    AppColors appColors,
    MapStatusAlertItem item,
  ) {
    final isDanger = item.severity == MapStatusAlertSeverity.danger;
    final bgColor = isDanger
        ? appColors.dangerContainer.withValues(alpha: 0.95)
        : appColors.warningContainer.withValues(alpha: 0.95);
    final borderColor = isDanger
        ? appColors.dangerBorder
        : appColors.warningBorder;
    final iconColor = isDanger ? appColors.danger : appColors.warning;
    final textColor = isDanger
        ? appColors.onDangerContainer
        : appColors.onWarningContainer;

    final canTap = onAlertTap != null && item.targetPatient != null;
    final showChevron = selectedPatient == null && canTap;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.md,
        boxShadow: [
          BoxShadow(
            color: appColors.softShadow,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.md,
          side: BorderSide(color: borderColor, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canTap ? () => onAlertTap!(item.targetPatient!) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(item.icon, color: iconColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.message,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
                if (showChevron) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: iconColor,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
