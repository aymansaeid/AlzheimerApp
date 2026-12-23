import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:permission_handler/permission_handler.dart';

/// Konum servisi ve izin durumunun uygulama genelindeki sadeleştirilmiş karşılığıdır.
enum LocationAccessStatus {
  /// İstenen izin seviyesi verildi ve konum kullanılabilir.
  granted,

  /// Yalnızca uygulama açıkken izin verildi; hasta için arka plan izni eksiktir.
  whileInUseOnly,

  /// Cihazın genel konum (GPS) servisi tamamen kapalı.
  serviceDisabled,

  /// İzin henüz verilmedi; kullanıcıya sistem penceresi gösterilebilir.
  denied,

  /// İzin kalıcı olarak reddedildi; kullanıcının ayarlara yönlendirilmesi gerekir.
  deniedForever,
}

/// Cihazın GPS servisi durumunu ve ön/arka plan konum izinlerini yöneten servistir.
///
/// Hasta rolünde güvenli bölge takibi için arka plan ("Her Zaman") izni zorunlu
/// tutulurken, takipçi rolünde yalnızca haritada kendi konumunu görmek için
/// uygulama açıkken izni yeterlidir.
@lazySingleton
class LocationPermissionService {
  /// Mevcut konum servisi ve izin durumunu kontrol eder.
  ///
  /// Hasta rolü için [requireAlways] parametresi `true` gönderilmelidir; bu
  /// durumda yalnızca ön plan izni varsa [LocationAccessStatus.whileInUseOnly]
  /// döndürülür.
  Future<LocationAccessStatus> checkStatus({bool requireAlways = false}) async {
    // Önce cihaz genelindeki GPS servisinin açık olup olmadığını kontrol et.
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAccessStatus.serviceDisabled;
    }

    // Mevcut OS iznini rol gereksinimine göre eşleştir.
    final permission = await Geolocator.checkPermission();
    return _mapPermission(permission, requireAlways: requireAlways);
  }

  /// Kullanıcıdan konum izni ister ve güncel durumu döndürür.
  ///
  /// [requireAlways] değeri `true` ise Android/iOS iki aşamalı izin kuralına
  /// uygun olarak önce kullanım sırası izni, ardından "Her Zaman" izni istenir.
  Future<LocationAccessStatus> requestPermission({
    bool requireAlways = false,
  }) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAccessStatus.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    // Ön plan izni alındıysa arka plan yükseltmesini ayrı çağrıyla iste.
    if (requireAlways && permission == LocationPermission.whileInUse) {
      await Permission.locationAlways.request();
    }

    return checkStatus(requireAlways: requireAlways);
  }

  /// Kullanıcıdan yalnızca uygulama açıkken geçerli ön plan konum izni ister.
  Future<LocationAccessStatus> requestForegroundPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAccessStatus.serviceDisabled;
    }

    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }

    return checkStatus(requireAlways: false);
  }

  /// Kullanıcıdan arka plan ("Her Zaman") konum izni ister.
  ///
  /// İzin hiç verilmemişse önce ön plan iznini ister; ön plan izni varsa ve
  /// kalıcı red söz konusu değilse arka plan iznine yükseltme talebi açar.
  Future<LocationAccessStatus> requestBackgroundPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAccessStatus.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return LocationAccessStatus.deniedForever;
    }

    if (permission == LocationPermission.whileInUse) {
      // Kalıcı red veya kısıtlama varsa sistem diyalogu tekrar açılmayacaktır.
      final alwaysStatus = await Permission.locationAlways.status;
      if (alwaysStatus.isPermanentlyDenied || alwaysStatus.isRestricted) {
        return LocationAccessStatus.deniedForever;
      }
      await Permission.locationAlways.request();
    }

    return checkStatus(requireAlways: true);
  }

  /// Arka plan konum izninin kalıcı olarak reddedilip reddedilmediğini veya
  /// ebeveyn/kurum kısıtına takılıp takılmadığını döndürür.
  Future<bool> isBackgroundPermissionPermanentlyDenied() async {
    final status = await Permission.locationAlways.status;
    return status.isPermanentlyDenied || status.isRestricted;
  }

  /// GPS kapalıysa konum ayarlarını, açıksa uygulama izin ayarlarını açar.
  Future<void> openSettings() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  /// Cihazın genel konum (GPS) ayarları ekranını açar.
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  /// Uygulamanın sistem izin ayarları ekranını açar.
  Future<void> openAppSettingsPage() async {
    await Geolocator.openAppSettings();
  }

  /// `geolocator` paketinden dönen [permission] değerini [requireAlways]
  /// şartına göre [LocationAccessStatus] karşılığına dönüştürür.
  LocationAccessStatus _mapPermission(
    LocationPermission permission, {
    required bool requireAlways,
  }) {
    switch (permission) {
      case LocationPermission.always:
        return LocationAccessStatus.granted;
      case LocationPermission.whileInUse:
        return requireAlways
            ? LocationAccessStatus.whileInUseOnly
            : LocationAccessStatus.granted;
      case LocationPermission.deniedForever:
        return LocationAccessStatus.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationAccessStatus.denied;
    }
  }
}
