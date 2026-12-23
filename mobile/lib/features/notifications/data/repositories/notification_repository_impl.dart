import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/features/medication/domain/entities/medicine.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import '../../domain/repository/notification_repository.dart';
import '../datasources/notification_local_data_source.dart';
import '../datasources/notification_remote_data_source.dart';

/// Uzak (FCM), yerel (`flutter_local_notifications`) ve sistem izin
/// (`permission_handler`) katmanlarını tek bir `NotificationRepository`
/// sözleşmesi altında birleştiren uygulamadır.
@LazySingleton(as: NotificationRepository)
class NotificationRepositoryImpl implements NotificationRepository {
  /// Firebase Cloud Messaging işlemlerini yürüten uzak veri kaynağı.
  final NotificationRemoteDataSource _remoteDataSource;

  /// Yerel bildirim gösterimi ve ilaç alarmlarını yöneten veri kaynağı.
  final NotificationLocalDataSource _localDataSource;

  /// Uzak ve yerel bildirim veri kaynaklarıyla repository'yi oluşturur.
  NotificationRepositoryImpl(
    this._remoteDataSource,
    this._localDataSource,
  );

  /// Önce işletim sistemi bildirim iznini, onaylanırsa FCM iznini ister.
  @override
  Future<bool> requestPermission() async {
    // Hem Android 13+/iOS sistem iznini hem FCM yetkilendirmesini sırayla iste.
    final status = await ph.Permission.notification.request();
    if (status.isGranted || status.isProvisional) {
      await _remoteDataSource.requestPermission();
      return true;
    }
    return false;
  }

  /// Cihazın güncel FCM token'ını uzak veri kaynağından getirir.
  @override
  Future<String?> getDeviceToken() => _remoteDataSource.getToken();

  /// Cihazın FCM token'ını geçersiz kılar.
  @override
  Future<void> deleteDeviceToken() => _remoteDataSource.deleteToken();

  /// Uygulama kapalıyken tıklanan ilk FCM mesajını döndürür.
  @override
  Future<RemoteMessage?> getInitialRemoteMessage() =>
      _remoteDataSource.getInitialMessage();

  /// Uygulama kapalıyken tıklanan ilk yerel bildirimin JSON payload'unu döndürür.
  @override
  Future<String?> getInitialLocalNotificationPayload() =>
      _localDataSource.getInitialNotificationPayload();

  /// Ön planda FCM sistem banner gösterimini devre dışı bırakır.
  @override
  Future<void> configureForegroundPresentation() =>
      _remoteDataSource.configureForegroundPresentation();

  /// Yenilenen FCM token akışı.
  @override
  Stream<String> get onTokenRefresh => _remoteDataSource.onTokenRefresh;

  /// Ön planda alınan FCM mesajları akışı.
  @override
  Stream<RemoteMessage> get onForegroundMessage =>
      _remoteDataSource.onForegroundMessage;

  /// Arka plandaki FCM bildirimine tıklanma akışı.
  @override
  Stream<RemoteMessage> get onMessageOpenedApp =>
      _remoteDataSource.onMessageOpenedApp;

  /// Yerel bildirime tıklanma akışı.
  @override
  Stream<String> get onLocalNotificationTap =>
      _localDataSource.onNotificationTap;

  /// Seçilen [channel] üzerinden anlık bir yerel bildirim gösterir.
  @override
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    LocalNotificationChannel channel = LocalNotificationChannel.general,
  }) {
    return _localDataSource.showNotification(
      id: id,
      title: title,
      body: body,
      payload: payload,
      channel: channel,
    );
  }

  /// İşletim sistemi bildirim izninin verilmiş olup olmadığını döndürür.
  @override
  Future<bool> checkPermissionStatus() async {
    final status = await ph.Permission.notification.status;
    return status.isGranted || status.isProvisional;
  }

  /// Bildirim izninin kalıcı olarak reddedilip reddedilmediğini kontrol eder.
  @override
  Future<bool> isPermissionPermanentlyDenied() async {
    final status = await ph.Permission.notification.status;
    return status.isPermanentlyDenied || status.isRestricted;
  }

  /// Kullanıcıyı uygulamanın sistem bildirim ayarları ekranına yönlendirir.
  @override
  Future<bool> openNotificationSettings() async {
    return await ph.openAppSettings();
  }

  /// Verilen [medications] listesine göre yerel ilaç hatırlatıcılarını eşitler.
  @override
  Future<void> syncMedicationReminders(List<Medicine> medications) {
    return _localDataSource.syncMedicationReminders(medications);
  }

  /// Belirtilen [medicineId] değerine ait tüm planlı yerel alarmları iptal eder.
  @override
  Future<void> cancelMedicationReminders(String medicineId) {
    return _localDataSource.cancelMedicationReminders(medicineId);
  }

  /// Yalnızca ilaç hatırlatıcı tipindeki tüm planlı yerel alarmları iptal eder.
  @override
  Future<void> cancelAllMedicationReminders() {
    return _localDataSource.cancelAllMedicationReminders();
  }

  /// Uygulamaya ait tüm yerel bildirim ve alarmları tamamen temizler.
  @override
  Future<void> cancelAllLocalNotifications() {
    return _localDataSource.cancelAllNotifications();
  }
}
