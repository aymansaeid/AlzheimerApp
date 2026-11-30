import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:mobile/features/medication/domain/entities/medicine.dart';
import '../../data/datasources/notification_local_data_source.dart';

abstract class NotificationRepository {
  Future<bool> requestPermission();
  Future<String?> getDeviceToken();
  Future<void> deleteDeviceToken();
  Future<RemoteMessage?> getInitialRemoteMessage();
  Future<String?> getInitialLocalNotificationPayload();
  Future<void> configureForegroundPresentation();
  Stream<String> get onTokenRefresh;
  Stream<RemoteMessage> get onForegroundMessage;
  Stream<RemoteMessage> get onMessageOpenedApp;
  Stream<String> get onLocalNotificationTap;
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    LocalNotificationChannel channel = LocalNotificationChannel.general,
  });
  Future<bool> checkPermissionStatus();
  Future<bool> isPermissionPermanentlyDenied(); // Kalıcı red kontrolü için
  Future<bool> openNotificationSettings();
  Future<void> syncMedicationReminders(List<Medicine> medications);
  Future<void> cancelMedicationReminders(String medicineId);
  Future<void> cancelAllMedicationReminders();
  Future<void> cancelAllLocalNotifications();
}
