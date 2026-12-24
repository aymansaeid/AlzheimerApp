import 'package:equatable/equatable.dart';
import 'package:mobile/features/location_tracking/data/services/location_permission_service.dart';

enum UserPermissionRole { patient, caregiver }

enum RequiredPermissionType {
  locationService,
  locationForeground,
  locationAlways,
  notification,
  exactAlarm,
  batteryOptimization,
}

class PermissionGuardSnapshot extends Equatable {
  final UserPermissionRole role;
  final List<RequiredPermissionType> missingPermissions;
  final bool isCurrentPermanentlyDenied;
  final LocationAccessStatus locationStatus;
  final bool isNotificationGranted;
  final bool isExactAlarmGranted;
  final bool isBatteryOptimizationIgnored;
  final int totalRequiredSteps;

  const PermissionGuardSnapshot({
    required this.role,
    required this.missingPermissions,
    required this.isCurrentPermanentlyDenied,
    required this.locationStatus,
    required this.isNotificationGranted,
    this.isExactAlarmGranted = true,
    this.isBatteryOptimizationIgnored = true,
    required this.totalRequiredSteps,
  });

  RequiredPermissionType? get currentBlockingPermission =>
      missingPermissions.isEmpty ? null : missingPermissions.first;

  bool get isAllGranted => missingPermissions.isEmpty;

  int get completedStepsCount {
    if (role == UserPermissionRole.caregiver) {
      return isNotificationGranted ? 1 : 0;
    }
    return (locationStatus == LocationAccessStatus.granted ? 1 : 0) +
        (isNotificationGranted ? 1 : 0) +
        (isExactAlarmGranted ? 1 : 0) +
        (isBatteryOptimizationIgnored ? 1 : 0);
  }

  @override
  List<Object?> get props => [
        role,
        missingPermissions,
        isCurrentPermanentlyDenied,
        locationStatus,
        isNotificationGranted,
        isExactAlarmGranted,
        isBatteryOptimizationIgnored,
        totalRequiredSteps,
      ];
}
