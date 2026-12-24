import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:permission_handler/permission_handler.dart';

/// Android cihazlarda yerel ilaç bildirimlerinin uyku/Doze modunda gecikmeden
/// tetiklenmesi için gereken kesin alarm ve pil optimizasyonu izinlerini yönetir.
abstract class AndroidAlarmPowerService {
  /// Kesin alarm (`SCHEDULE_EXACT_ALARM`) izninin verilip verilmediğini döndürür.
  Future<bool> isExactAlarmGranted();

  /// Kesin alarm izni ister veya ilgili ayar ekranını açar; güncel durumu döndürür.
  Future<bool> requestExactAlarmPermission();

  /// Uygulamanın Android pil optimizasyonundan muaf olup olmadığını döndürür.
  Future<bool> isBatteryOptimizationIgnored();

  /// Pil optimizasyonunu yoksayma izni ister; güncel durumu döndürür.
  Future<bool> requestIgnoreBatteryOptimization();

  /// Uygulamanın sistem ayarları ekranını açar.
  Future<void> openAppSettingsPage();
}

@LazySingleton(as: AndroidAlarmPowerService)
class AndroidAlarmPowerServiceImpl implements AndroidAlarmPowerService {
  @override
  Future<bool> isExactAlarmGranted() async {
    if (!Platform.isAndroid) return true;
    final status = await Permission.scheduleExactAlarm.status;
    return status.isGranted;
  }

  @override
  Future<bool> requestExactAlarmPermission() async {
    if (!Platform.isAndroid) return true;
    final status = await Permission.scheduleExactAlarm.request();
    return status.isGranted;
  }

  @override
  Future<bool> isBatteryOptimizationIgnored() async {
    if (!Platform.isAndroid) return true;
    final status = await Permission.ignoreBatteryOptimizations.status;
    return status.isGranted;
  }

  @override
  Future<bool> requestIgnoreBatteryOptimization() async {
    if (!Platform.isAndroid) return true;
    final status = await Permission.ignoreBatteryOptimizations.request();
    return status.isGranted;
  }

  @override
  Future<void> openAppSettingsPage() async {
    await openAppSettings();
  }
}
