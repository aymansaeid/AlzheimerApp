import 'package:shared_preferences/shared_preferences.dart';

/// Arka plan FCM handler'ı ile ön plan isolate'ı arasında bakım ekibi
/// yenileme sinyalini `SharedPreferences` üzerinden taşıyan yardımcı sınıftır.
///
/// Uygulama arka planda veya kapalıyken gelen `NETWORK_UPDATED` sessiz/veri
/// push mesajları doğrudan BLoC'lara erişemediği için bu bayrak diske yazılır
/// ve uygulama tekrar açıldığında tüketilir.
class NetworkSyncFlagStorage {
  /// Bekleyen bakım ekibi yenilemesi olup olmadığını tutan boolean anahtar.
  static const String _pendingKey = 'pending_network_refresh';

  /// Yenilenmesi gereken hasta kimliklerini tutan liste anahtarı.
  static const String _patientIdsKey = 'pending_network_refresh_patient_ids';

  /// Yalnızca statik metotlarla kullanıldığı için örneklenmesini engeller.
  const NetworkSyncFlagStorage._();

  /// Arka planda alınan `NETWORK_UPDATED` bilgisini ve opsiyonel [patientId]
  /// değerini kalıcı olarak işaretler.
  ///
  /// Farklı isolate'lar arasında güncel veriyi okumak için yazmadan önce
  /// `prefs.reload()` çağrılır.
  static Future<void> markPending({String? patientId}) async {
    final prefs = await SharedPreferences.getInstance();
    // Isolate'lar arası önbellek tutarsızlığını önlemek için diskten tazele.
    await prefs.reload();
    await prefs.setBool(_pendingKey, true);

    final trimmedId = patientId?.trim();
    if (trimmedId != null && trimmedId.isNotEmpty) {
      final existing = List<String>.from(
        prefs.getStringList(_patientIdsKey) ?? const [],
      );
      if (!existing.contains(trimmedId)) {
        existing.add(trimmedId);
        await prefs.setStringList(_patientIdsKey, existing);
      }
    }
  }

  /// Diskte bekleyen bakım ekibi yenileme bayrağını ve hasta ID listesini
  /// okuyup hemen temizler.
  static Future<({bool hasPending, List<String> patientIds})>
  consumePending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final hasPending = prefs.getBool(_pendingKey) ?? false;
    final patientIds = List<String>.from(
      prefs.getStringList(_patientIdsKey) ?? const [],
    );

    if (hasPending || patientIds.isNotEmpty) {
      await prefs.remove(_pendingKey);
      await prefs.remove(_patientIdsKey);
    }

    return (hasPending: hasPending, patientIds: patientIds);
  }
}
