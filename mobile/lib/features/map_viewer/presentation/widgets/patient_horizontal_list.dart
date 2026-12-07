import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_cached_image.dart';
import '../../domain/entities/patient_entity.dart';

class PatientHorizontalList extends StatelessWidget {
  final List<PatientEntity> patients;
  final String? selectedPatientId;
  final ValueChanged<PatientEntity> onPatientTap;

  const PatientHorizontalList({
    super.key,
    required this.patients,
    required this.selectedPatientId,
    required this.onPatientTap,
  });

  String _getInitials(String fullName) {
    if (fullName.trim().isEmpty) return '?';
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  Widget _buildAvatar(
    BuildContext context,
    PatientEntity patient, {
    required bool isSelected,
  }) {
    final theme = Theme.of(context);
    final appColors = theme.appColors;
    final infoColor = appColors.info;
    final trimmedUrl = patient.profilePhotoUrl?.trim();
    final hasImage = trimmedUrl != null && trimmedUrl.isNotEmpty;
    final fallback = CircleAvatar(
      radius: 22,
      backgroundColor: isSelected
          ? appColors.onInfo.withValues(alpha: 0.22)
          : infoColor.withValues(alpha: 0.15),
      child: Text(
        _getInitials(patient.name),
        style: theme.textTheme.labelLarge?.copyWith(
          color: isSelected ? appColors.onInfo : infoColor,
        ),
      ),
    );

    if (!hasImage) return fallback;

    return SizedBox(
      width: 44,
      height: 44,
      child: ClipOval(
        child: AppCachedImage(
          imageUrl: trimmedUrl,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.15),
          placeholderBuilder: (_) => fallback,
          errorBuilder: (_) => fallback,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: patients.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;
          final appColors = theme.appColors;
          final patient = patients[index];
          final isSelected = patient.id == selectedPatientId;
          final isOut = patient.isOutOfSafeZone;
          final isStale = patient.isLocationStale();
          final battery = patient.batteryLevel;
          final isLowBattery = battery != null && battery < 20;

          final borderColor = isOut
              ? appColors.danger
              : (isSelected
                    ? appColors.info
                    : (isStale ? appColors.warning : colorScheme.surface));

          final IconData batteryIcon;
          final Color batteryColor;
          final String batteryText;

          if (battery == null) {
            batteryIcon = Icons.battery_unknown;
            batteryColor = isSelected
                ? appColors.onInfo.withValues(alpha: 0.8)
                : colorScheme.onSurfaceVariant;
            batteryText = '—';
          } else if (patient.isCharging) {
            batteryIcon = Icons.battery_charging_full;
            batteryColor = isSelected
                ? appColors.onInfo.withValues(alpha: 0.8)
                : appColors.success;
            batteryText = '%$battery';
          } else if (isLowBattery) {
            batteryIcon = Icons.battery_alert;
            batteryColor = isSelected ? appColors.onInfo : appColors.danger;
            batteryText = '%$battery';
          } else {
            batteryIcon = Icons.battery_std;
            batteryColor = isSelected
                ? appColors.onInfo.withValues(alpha: 0.8)
                : colorScheme.onSurfaceVariant;
            batteryText = '%$battery';
          }

          return GestureDetector(
            onTap: () => onPatientTap(patient),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? appColors.info.withValues(alpha: 0.95)
                    : colorScheme.surface.withValues(alpha: 0.94),
                borderRadius: AppRadius.xl,
                border: Border.all(color: borderColor, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: appColors.softShadow,
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    children: [
                      _buildAvatar(context, patient, isSelected: isSelected),
                      if (isOut)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: appColors.danger,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: appColors.onDanger,
                            ),
                          ),
                        )
                      else if (isStale)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: appColors.warning,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.location_disabled_rounded,
                              size: 14,
                              color: appColors.onWarning,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.name,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? appColors.onInfo
                              : colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            batteryIcon,
                            size: 14,
                            color: batteryColor,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            batteryText,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isSelected
                                  ? appColors.onInfo.withValues(alpha: 0.85)
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
