import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/features/medication/domain/entities/medicine.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import '../../domain/repository/notification_repository.dart';
import '../datasources/notification_local_data_source.dart';
import '../datasources/notification_remote_data_source.dart';

@LazySingleton(as: NotificationRepository)
class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDataSource _remoteDataSource;
  final NotificationLocalDataSource _localDataSource;

  NotificationRepositoryImpl(
    this._remoteDataSource,
    this._localDataSource,
  );

  @override
  Future<bool> requestPermission() async {
    // Hem sistem iznini hem FCM iznini ister
    final status = await ph.Permission.notification.request();
    if (status.isGranted || status.isProvisional) {
      await _remoteDataSource.requestPermission();
      return true;
    }
    return false;
  }

  @override
  Future<String?> getDeviceToken() => _remoteDataSource.getToken();

  @override
  Future<void> deleteDeviceToken() => _remoteDataSource.deleteToken();

  @override
  Future<RemoteMessage?> getInitialRemoteMessage() =>
      _remoteDataSource.getInitialMessage();

  @override
  Future<String?> getInitialLocalNotificationPayload() =>
      _localDataSource.getInitialNotificationPayload();

  @override
  Future<void> configureForegroundPresentation() =>
      _remoteDataSource.configureForegroundPresentation();

  @override
  Stream<String> get onTokenRefresh => _remoteDataSource.onTokenRefresh;

  @override
  Stream<RemoteMessage> get onForegroundMessage =>
      _remoteDataSource.onForegroundMessage;

  @override
  Stream<RemoteMessage> get onMessageOpenedApp =>
      _remoteDataSource.onMessageOpenedApp;

  @override
  Stream<String> get onLocalNotificationTap =>
      _localDataSource.onNotificationTap;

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

  @override
  Future<bool> checkPermissionStatus() async {
    final status = await ph.Permission.notification.status;
    return status.isGranted || status.isProvisional;
  }

  @override
  Future<bool> isPermissionPermanentlyDenied() async {
    final status = await ph.Permission.notification.status;
    return status.isPermanentlyDenied || status.isRestricted;
  }

  @override
  Future<bool> openNotificationSettings() async {
    return await ph.openAppSettings();
  }

  @override
  Future<void> syncMedicationReminders(List<Medicine> medications) {
    return _localDataSource.syncMedicationReminders(medications);
  }

  @override
  Future<void> cancelMedicationReminders(String medicineId) {
    return _localDataSource.cancelMedicationReminders(medicineId);
  }

  @override
  Future<void> cancelAllMedicationReminders() {
    return _localDataSource.cancelAllMedicationReminders();
  }

  @override
  Future<void> cancelAllLocalNotifications() {
    return _localDataSource.cancelAllNotifications();
  }
}
