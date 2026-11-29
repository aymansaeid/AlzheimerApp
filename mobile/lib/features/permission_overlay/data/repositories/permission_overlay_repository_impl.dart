import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:mobile/features/location_tracking/data/services/location_bg_service.dart';
import 'package:mobile/features/location_tracking/data/services/location_permission_service.dart';
import 'package:mobile/features/notifications/domain/repository/notification_repository.dart';
import 'package:mobile/features/notifications/service/notification_service.dart';

import '../../domain/entities/permission_guard_snapshot.dart';
import '../../domain/repositories/permission_overlay_repository.dart';

@LazySingleton(as: PermissionOverlayRepository)
class PermissionOverlayRepositoryImpl implements PermissionOverlayRepository {
  final LocationPermissionService _locationPermissionService;
  final NotificationRepository _notificationRepository;
  final NotificationService _notificationService;

  bool _requestedAlwaysLocationOnce = false;
  bool _requestedNotificationOnce = false;

  PermissionOverlayRepositoryImpl(
    this._locationPermissionService,
    this._notificationRepository,
    this._notificationService,
  );

  @override
  void resetSessionState() {
    _requestedAlwaysLocationOnce = false;
    _requestedNotificationOnce = false;
  }

  @override
  Future<PermissionGuardSnapshot> checkRequiredPermissions(
    UserPermissionRole role,
  ) async {
    final missingPermissions = <RequiredPermissionType>[];
    var locationStatus = LocationAccessStatus.granted;
    final bool isNotificationGranted;

    if (role == UserPermissionRole.patient) {
      locationStatus = await _locationPermissionService.checkStatus(
        requireAlways: true,
      );

      if (locationStatus == LocationAccessStatus.serviceDisabled) {
        missingPermissions.add(RequiredPermissionType.locationService);
      } else if (locationStatus == LocationAccessStatus.denied ||
          locationStatus == LocationAccessStatus.deniedForever) {
        missingPermissions.add(RequiredPermissionType.locationForeground);
      } else if (locationStatus == LocationAccessStatus.whileInUseOnly) {
        missingPermissions.add(RequiredPermissionType.locationAlways);
      }

      isNotificationGranted = await _notificationRepository
          .checkPermissionStatus();
      if (!isNotificationGranted) {
        missingPermissions.add(RequiredPermissionType.notification);
      }

      if (locationStatus == LocationAccessStatus.granted) {
        unawaited(LocationBgService.startTrackingIfNeeded());
      } else {
        unawaited(LocationBgService.stopTracking());
      }

      if (isNotificationGranted) {
        unawaited(_notificationService.syncFcmTokenIfAuthenticated());
      }
    } else {
      isNotificationGranted = await _notificationRepository
          .checkPermissionStatus();
      if (!isNotificationGranted) {
        missingPermissions.add(RequiredPermissionType.notification);
      }

      unawaited(LocationBgService.stopTracking());

      if (isNotificationGranted) {
        unawaited(_notificationService.syncFcmTokenIfAuthenticated());
      }
    }

    final currentBlocking = missingPermissions.isEmpty
        ? null
        : missingPermissions.first;

    final isCurrentPermanentlyDenied = switch (currentBlocking) {
      null => false,
      RequiredPermissionType.locationService => false,
      RequiredPermissionType.locationForeground =>
        locationStatus == LocationAccessStatus.deniedForever,
      RequiredPermissionType.locationAlways =>
        _requestedAlwaysLocationOnce ||
            await _locationPermissionService
                .isBackgroundPermissionPermanentlyDenied(),
      RequiredPermissionType.notification =>
        _requestedNotificationOnce ||
            await _notificationRepository.isPermissionPermanentlyDenied(),
    };

    return PermissionGuardSnapshot(
      role: role,
      missingPermissions: missingPermissions,
      isCurrentPermanentlyDenied: isCurrentPermanentlyDenied,
      locationStatus: locationStatus,
      isNotificationGranted: isNotificationGranted,
      totalRequiredSteps: role == UserPermissionRole.patient ? 2 : 1,
    );
  }

  @override
  Future<PermissionGuardSnapshot> requestPermission(
    UserPermissionRole role,
    RequiredPermissionType type,
  ) async {
    switch (type) {
      case RequiredPermissionType.locationService:
        await _locationPermissionService.openLocationSettings();
      case RequiredPermissionType.locationForeground:
        final currentStatus = await _locationPermissionService.checkStatus(
          requireAlways: true,
        );
        if (currentStatus == LocationAccessStatus.deniedForever) {
          await _locationPermissionService.openAppSettingsPage();
        } else {
          final res = await _locationPermissionService
              .requestForegroundPermission();
          if (res == LocationAccessStatus.deniedForever) {
            await _locationPermissionService.openAppSettingsPage();
          }
        }
      case RequiredPermissionType.locationAlways:
        if (_requestedAlwaysLocationOnce ||
            await _locationPermissionService
                .isBackgroundPermissionPermanentlyDenied()) {
          await _locationPermissionService.openAppSettingsPage();
        } else {
          _requestedAlwaysLocationOnce = true;
          final res = await _locationPermissionService
              .requestBackgroundPermission();
          if (res != LocationAccessStatus.granted &&
              (res == LocationAccessStatus.deniedForever ||
                  await _locationPermissionService
                      .isBackgroundPermissionPermanentlyDenied())) {
            await _locationPermissionService.openAppSettingsPage();
          }
        }
      case RequiredPermissionType.notification:
        if (_requestedNotificationOnce ||
            await _notificationRepository.isPermissionPermanentlyDenied()) {
          await _notificationRepository.openNotificationSettings();
        } else {
          _requestedNotificationOnce = true;
          final granted = await _notificationRepository.requestPermission();
          if (!granted &&
              await _notificationRepository.isPermissionPermanentlyDenied()) {
            await _notificationRepository.openNotificationSettings();
          }
        }
    }

    return checkRequiredPermissions(role);
  }

  @override
  Future<void> openSettingsFor(RequiredPermissionType type) async {
    switch (type) {
      case RequiredPermissionType.locationService:
        await _locationPermissionService.openLocationSettings();
      case RequiredPermissionType.locationForeground:
      case RequiredPermissionType.locationAlways:
        await _locationPermissionService.openAppSettingsPage();
      case RequiredPermissionType.notification:
        await _notificationRepository.openNotificationSettings();
    }
  }
}
