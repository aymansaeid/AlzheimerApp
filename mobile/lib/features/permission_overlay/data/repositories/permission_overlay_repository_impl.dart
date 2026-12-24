import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:mobile/features/location_tracking/data/services/location_bg_service.dart';
import 'package:mobile/features/location_tracking/data/services/location_permission_service.dart';
import 'package:mobile/features/notifications/domain/repository/notification_repository.dart';
import 'package:mobile/features/notifications/service/notification_service.dart';

import '../../domain/entities/permission_guard_snapshot.dart';
import '../../domain/repositories/permission_overlay_repository.dart';
import '../../services/android_alarm_power_service.dart';

/// Kullanıcının rolüne göre zorunlu konum, bildirim, kesin alarm ve pil
/// optimizasyonu izinlerini denetleyen repository uygulamasıdır.
///
/// İzinler tamamlandığında hasta cihazında arka plan konum servisini otomatik
/// olarak başlatır, takipçi cihazında veya eksik izinde servisi durdurur ve
/// bildirim izni varsa FCM token senkronizasyonunu tetikler.
@LazySingleton(as: PermissionOverlayRepository)
class PermissionOverlayRepositoryImpl implements PermissionOverlayRepository {
  /// GPS servisi ve ön/arka plan konum izinlerini sorgulayan servis.
  final LocationPermissionService _locationPermissionService;

  /// Sistem bildirim iznini ve FCM izin akışını yöneten repository.
  final NotificationRepository _notificationRepository;

  /// Bildirim izni verildiğinde FCM token'ı backend'e senkronize eden servis.
  final NotificationService _notificationService;

  /// Android kesin alarm ve pil optimizasyonu muafiyet izinlerini yöneten servis.
  final AndroidAlarmPowerService _androidAlarmPowerService;

  /// Oturum boyunca arka plan konum izninin en az bir kez sorulup sorulmadığı.
  bool _requestedAlwaysLocationOnce = false;

  /// Oturum boyunca bildirim izninin en az bir kez sorulup sorulmadığı.
  bool _requestedNotificationOnce = false;

  PermissionOverlayRepositoryImpl(
    this._locationPermissionService,
    this._notificationRepository,
    this._notificationService,
    this._androidAlarmPowerService,
  );

  /// Oturum içi tek seferlik izin isteme bayraklarını sıfırlar.
  @override
  void resetSessionState() {
    _requestedAlwaysLocationOnce = false;
    _requestedNotificationOnce = false;
  }

  /// Verilen [role] için eksik zorunlu izinleri tespit eder ve yan etki olarak
  /// konum servisi ile FCM token senkronizasyonunu güncel duruma hizalar.
  ///
  /// Hasta rolünde "Her Zaman" konum izni verildiğinde
  /// `LocationBgService.startTrackingIfNeeded` çağrılır; izin eksikse veya
  /// kullanıcı takipçi ise `LocationBgService.stopTracking` çalıştırılır.
  @override
  Future<PermissionGuardSnapshot> checkRequiredPermissions(
    UserPermissionRole role,
  ) async {
    final missingPermissions = <RequiredPermissionType>[];
    var locationStatus = LocationAccessStatus.granted;
    final bool isNotificationGranted;
    var isExactAlarmGranted = true;
    var isBatteryOptimizationIgnored = true;

    if (role == UserPermissionRole.patient) {
      // Hasta rolünde arka plan takibi zorunlu olduğu için requireAlways=true kullanılır.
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

      isExactAlarmGranted = await _androidAlarmPowerService
          .isExactAlarmGranted();
      if (!isExactAlarmGranted) {
        missingPermissions.add(RequiredPermissionType.exactAlarm);
      }

      isBatteryOptimizationIgnored = await _androidAlarmPowerService
          .isBatteryOptimizationIgnored();
      if (!isBatteryOptimizationIgnored) {
        missingPermissions.add(RequiredPermissionType.batteryOptimization);
      }

      // Tüm konum izinleri tamamsa arka plan takip servisini başlat, değilse durdur.
      if (locationStatus == LocationAccessStatus.granted) {
        unawaited(LocationBgService.startTrackingIfNeeded());
      } else {
        unawaited(LocationBgService.stopTracking());
      }

      // Bildirim izni verildiyse FCM token'ı backend ile eşitle.
      if (isNotificationGranted) {
        unawaited(_notificationService.syncFcmTokenIfAuthenticated());
      }
    } else {
      isNotificationGranted = await _notificationRepository
          .checkPermissionStatus();
      if (!isNotificationGranted) {
        missingPermissions.add(RequiredPermissionType.notification);
      }

      // Takipçi cihazında arka plan konum gönderim servisi asla çalışmamalıdır.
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
      RequiredPermissionType.exactAlarm => false,
      RequiredPermissionType.batteryOptimization => false,
    };

    return PermissionGuardSnapshot(
      role: role,
      missingPermissions: missingPermissions,
      isCurrentPermanentlyDenied: isCurrentPermanentlyDenied,
      locationStatus: locationStatus,
      isNotificationGranted: isNotificationGranted,
      isExactAlarmGranted: isExactAlarmGranted,
      isBatteryOptimizationIgnored: isBatteryOptimizationIgnored,
      totalRequiredSteps: role == UserPermissionRole.patient ? 4 : 1,
    );
  }

  /// İstenen [type] izni için sistem penceresini veya ayarlar ekranını açar ve
  /// ardından [checkRequiredPermissions] ile güncel durumu döndürür.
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
      case RequiredPermissionType.exactAlarm:
        await _androidAlarmPowerService.requestExactAlarmPermission();
      case RequiredPermissionType.batteryOptimization:
        await _androidAlarmPowerService.requestIgnoreBatteryOptimization();
    }

    return checkRequiredPermissions(role);
  }

  /// Eksik olan [type] iznine karşılık gelen cihaz ayarları ekranını açar.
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
      case RequiredPermissionType.exactAlarm:
      case RequiredPermissionType.batteryOptimization:
        await _androidAlarmPowerService.openAppSettingsPage();
    }
  }
}
