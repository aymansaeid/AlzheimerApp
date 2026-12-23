import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Firebase Cloud Messaging (FCM) uzak bildirim işlemlerinin soyut sözleşmesidir.
abstract class NotificationRemoteDataSource {
  /// Kullanıcıdan FCM push bildirim izni ister.
  Future<bool> requestPermission();

  /// Cihazın güncel FCM kayıt token'ını döndürür.
  Future<String?> getToken();

  /// Cihazın FCM token'ını geçersiz kılar (ör. çıkış yaparken).
  Future<void> deleteToken();

  /// Uygulama kapalıyken bir FCM bildirimine tıklanarak açıldıysa ilk mesajı döndürür.
  Future<RemoteMessage?> getInitialMessage();

  /// Ön planda gelen FCM mesajlarının sistem tarafından otomatik gösterim ayarını yapar.
  Future<void> configureForegroundPresentation();

  /// FCM token yenilendiğinde yeni token'ı yayınlayan akış.
  Stream<String> get onTokenRefresh;

  /// Uygulama ön plandayken (foreground) gelen FCM mesajlarını yayınlayan akış.
  Stream<RemoteMessage> get onForegroundMessage;

  /// Uygulama arka plandayken bir FCM bildirimine tıklandığında tetiklenen akış.
  Stream<RemoteMessage> get onMessageOpenedApp;
}

/// `FirebaseMessaging` örneğini sarmalayan uzak bildirim veri kaynağı uygulamasıdır.
@LazySingleton(as: NotificationRemoteDataSource)
class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  /// Firebase Messaging singleton istemcisi.
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  /// Alert, rozet ve ses izinlerini talep eder; `authorized` veya `provisional`
  /// sonucu dönerse `true` üretir.
  @override
  Future<bool> requestPermission() async {
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  /// Cihazın FCM token'ını güvenli biçimde alır.
  ///
  /// iOS'ta APNS token'ı henüz hazır olmayabileceği için FCM token istenmeden
  /// önce en fazla 3 kez (400 ms aralıkla) APNS token kontrolü yapılır.
  @override
  Future<String?> getToken() async {
    try {
      // iOS'ta APNS token hazır olmadan getToken() çağrısı null/hata dönebilir.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        for (var attempt = 0; attempt < 3; attempt++) {
          final apnsToken = await _fcm.getAPNSToken();
          if (apnsToken != null && apnsToken.isNotEmpty) {
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 400));
        }
      }
      return await _fcm.getToken();
    } catch (e) {
      debugPrint('FCM getToken error: $e');
      return null;
    }
  }

  /// Mevcut cihaz FCM token'ını Firebase sunucularından siler.
  @override
  Future<void> deleteToken() async {
    try {
      await _fcm.deleteToken();
    } catch (e) {
      debugPrint('FCM deleteToken error: $e');
    }
  }

  /// Uygulama tamamen kapalıyken tıklanıp açılan ilk FCM mesajını döndürür.
  @override
  Future<RemoteMessage?> getInitialMessage() => _fcm.getInitialMessage();

  /// Ön planda iOS sistem banner, rozet ve ses sunumunu kapatır.
  ///
  /// Böylece ön plan bildirimleri yalnızca `NotificationService` üzerinden
  /// yerel bildirim olarak gösterilir ve çift bildirim oluşmaz.
  @override
  Future<void> configureForegroundPresentation() async {
    await _fcm.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: false,
      sound: false,
    );
  }

  /// Token yenileme olaylarını ileten FCM akışı.
  @override
  Stream<String> get onTokenRefresh => _fcm.onTokenRefresh;

  /// Uygulama açıkken gelen FCM mesajlarını ileten akış.
  @override
  Stream<RemoteMessage> get onForegroundMessage => FirebaseMessaging.onMessage;

  /// Arka plandaki FCM bildirimine tıklanma olayını ileten akış.
  @override
  Stream<RemoteMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp;
}
