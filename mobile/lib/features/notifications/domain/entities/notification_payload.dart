import 'dart:convert';
import 'package:equatable/equatable.dart';

/// Uygulamanın tanıdığı tüm uzak (FCM) ve yerel bildirim eylem türleridir.
enum NotificationActionType {
  /// Hasta tanımlı güvenli bölgenin dışına çıktı.
  safeZoneExit,

  /// Hasta güvenli bölgeye geri döndü.
  safeZoneReturn,

  /// Hastadan uzun süredir konum bilgisi alınamıyor.
  locationLost,

  /// Kayıp olan hasta konumu tekrar alınmaya başlandı.
  locationRestored,

  /// Hasta acil durum (SOS) butonunu tetikledi.
  emergencySos,

  /// Hastanın planlanan bir ilaç dozu kaçırıldı veya gecikti.
  medicationMissed,

  /// Hasta cihazında çalan yerel veya uzak ilaç hatırlatıcısı.
  medicationReminder,

  /// Bakım ekibinde yönetici yetkisi devredildi.
  roleUpdated,

  /// Bakım ekibine yeni bir üye katıldı.
  careTeamJoined,

  /// Kullanıcı bir hastanın bakım ekibinden çıkarıldı.
  careTeamRemoved,

  /// Arayüzün sessizce yenilenmesini isteyen ağ güncelleme sinyali.
  networkUpdated,

  /// Desteklenmeyen veya sınıflandırılmamış bildirim türü.
  unknown,
}

/// FCM `data` haritasından veya yerel bildirim JSON'undan üretilen,
/// tip güvenli bildirim yükü (payload) varlığıdır.
class NotificationPayload extends Equatable {
  /// Çözümlenmiş bildirim aksiyon türü.
  final NotificationActionType actionType;

  /// Payload içindeki ham `type` dizesi.
  final String rawType;

  /// İlgili hastanın benzersiz kimliği.
  final String? patientId;

  /// İlgili hastanın görünen adı.
  final String? patientName;

  /// İhlal veya dönüş yaşanan güvenli bölgenin adı.
  final String? zoneName;

  /// Kaçırılan doz kaydının kimliği.
  final String? medicineLogId;

  /// İlaç tanımının kimliği.
  final String? medicineId;

  /// İlacın görünen adı.
  final String? medicineName;

  /// Dozun planlanan saati (`HH:mm`).
  final String? scheduledTime;

  /// Backend uyarı merkezi kaydının kimliği (okundu işaretleme için).
  final String? alertId;

  /// Bakım ekibine katılan üyenin adı.
  final String? memberName;

  /// Olayın alt değişim türü (varsa).
  final String? change;

  /// Bildirimle gelen ek açıklama veya özel mesaj.
  final String? message;

  /// Bildirim anındaki enlem bilgisi.
  final double? latitude;

  /// Bildirim anındaki boylam bilgisi.
  final double? longitude;

  /// Güvenli bölge dışı bildiriminin tekrar hatırlatma olup olmadığı.
  final bool isReminder;

  /// Hastanın kaç dakikadır güvenli bölge dışında olduğu.
  final int? minutesOutside;

  /// Hastadan son konum alınan yerel zaman damgası.
  final DateTime? lastSeenAt;

  /// Konum sessizliğinin kaç dakikadır sürdüğü.
  final int? minutesSilent;

  /// Bildirim anındaki hasta cihazı pil yüzdesi.
  final int? batteryLevel;

  /// Değiştirilemez ham payload verisi.
  final Map<String, dynamic> rawData;

  /// Tüm bildirim alanlarıyla yeni bir [NotificationPayload] oluşturur.
  const NotificationPayload({
    required this.actionType,
    required this.rawType,
    this.patientId,
    this.patientName,
    this.zoneName,
    this.medicineLogId,
    this.medicineId,
    this.medicineName,
    this.scheduledTime,
    this.alertId,
    this.memberName,
    this.change,
    this.message,
    this.latitude,
    this.longitude,
    this.isReminder = false,
    this.minutesOutside,
    this.lastSeenAt,
    this.minutesSilent,
    this.batteryLevel,
    this.rawData = const {},
  });

  /// Ham [data] haritasını tip güvenli [NotificationPayload] nesnesine dönüştürür.
  factory NotificationPayload.fromMap(Map<String, dynamic> data) {
    final rawType = data['type']?.toString().trim() ?? '';
    final actionType = switch (rawType) {
      'SAFEZONE_EXIT' => NotificationActionType.safeZoneExit,
      'SAFEZONE_RETURN' => NotificationActionType.safeZoneReturn,
      'LOCATION_LOST' => NotificationActionType.locationLost,
      'LOCATION_RESTORED' => NotificationActionType.locationRestored,
      'EMERGENCY_SOS' => NotificationActionType.emergencySos,
      'MEDICATION_MISSED' ||
      'MEDICATION_DELAYED' => NotificationActionType.medicationMissed,
      'MEDICATION_REMINDER' ||
      'MED_REMINDER' => NotificationActionType.medicationReminder,
      'ROLE_UPDATED' || 'ADMIN_GRANTED' => NotificationActionType.roleUpdated,
      'CARE_TEAM_JOINED' => NotificationActionType.careTeamJoined,
      'CARE_TEAM_REMOVED' => NotificationActionType.careTeamRemoved,
      'NETWORK_UPDATED' => NotificationActionType.networkUpdated,
      _ => NotificationActionType.unknown,
    };

    return NotificationPayload(
      actionType: actionType,
      rawType: rawType,
      patientId: _readNonEmptyString(data['patientId']),
      patientName: _readNonEmptyString(data['patientName']),
      zoneName: _readNonEmptyString(data['zoneName']),
      medicineLogId: _readNonEmptyString(data['medicineLogId']),
      medicineId: _readNonEmptyString(data['medicineId']),
      medicineName: _readNonEmptyString(data['medicineName']),
      scheduledTime:
          _readNonEmptyString(data['scheduledTime']) ??
          _readNonEmptyString(data['scheduleTime']),
      alertId: _readNonEmptyString(data['alertId']),
      memberName: _readNonEmptyString(data['memberName']),
      change: _readNonEmptyString(data['change']),
      message: _readNonEmptyString(data['message']),
      latitude: _parseDouble(data['latitude']),
      longitude: _parseDouble(data['longitude']),
      isReminder: _parseBool(data['isReminder']),
      minutesOutside: _parseInt(data['minutesOutside']),
      lastSeenAt: _parseDateTime(data['lastSeenAt']),
      minutesSilent: _parseInt(data['minutesSilent']),
      batteryLevel: _parseInt(data['batteryLevel']),
      rawData: Map<String, dynamic>.unmodifiable(data),
    );
  }

  /// JSON dizgesi olarak verilen [rawJson] değerini ayrıştırır; geçersizse
  /// `null` döndürür.
  static NotificationPayload? tryFromJsonString(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic>) {
        return NotificationPayload.fromMap(decoded);
      }
      if (decoded is Map) {
        return NotificationPayload.fromMap(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Boş veya yalnızca boşluk içeren değerleri `null` olarak normalize eder.
  static String? _readNonEmptyString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  /// Dinamik değeri güvenli biçimde `double` türüne çevirir.
  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }

  /// Dinamik değeri güvenli biçimde `int` türüne çevirir.
  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  /// Dinamik boolean veya `'true'` dizgesini `bool` değerine çevirir.
  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    return value?.toString().trim().toLowerCase() == 'true';
  }

  /// ISO tarih dizgesini yerel saat diliminde `DateTime` nesnesine çevirir.
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString().trim())?.toLocal();
  }

  /// Bildirimin yalnızca takipçi (caregiver) rolüne yönelik olup olmadığı.
  bool get isCaregiverAction => switch (actionType) {
    NotificationActionType.safeZoneExit ||
    NotificationActionType.safeZoneReturn ||
    NotificationActionType.locationLost ||
    NotificationActionType.locationRestored ||
    NotificationActionType.emergencySos ||
    NotificationActionType.medicationMissed ||
    NotificationActionType.roleUpdated ||
    NotificationActionType.careTeamJoined ||
    NotificationActionType.careTeamRemoved => true,
    _ => false,
  };

  /// Bildirimin yalnızca hasta (patient) rolüne yönelik olup olmadığı.
  bool get isPatientAction =>
      actionType == NotificationActionType.medicationReminder;

  /// Bildirimin uyarı merkezinde yeni kayıt olarak gösterilmesi gerekip gerekmediği.
  bool get isAlertCenterEvent => switch (actionType) {
    NotificationActionType.safeZoneExit => !isReminder,
    NotificationActionType.emergencySos ||
    NotificationActionType.medicationMissed ||
    NotificationActionType.locationLost => true,
    _ => false,
  };

  /// Bildirimin hastanın konum veya güvenli bölge durumunu değiştirip değiştirmediği.
  bool get isLocationStatusEvent => switch (actionType) {
    NotificationActionType.safeZoneExit ||
    NotificationActionType.safeZoneReturn ||
    NotificationActionType.locationLost ||
    NotificationActionType.locationRestored => true,
    _ => false,
  };

  /// Bildirimin bakım ekibi üyeliği veya rol değişimiyle ilgili olup olmadığı.
  bool get isCareTeamEvent => switch (actionType) {
    NotificationActionType.roleUpdated ||
    NotificationActionType.careTeamJoined ||
    NotificationActionType.careTeamRemoved ||
    NotificationActionType.networkUpdated => true,
    _ => false,
  };

  /// Aynı bildirime art arda gelen çift tıklamaları ayırt etmek için kullanılan anahtar.
  String get dedupKey {
    final base =
        '$rawType|${alertId ?? medicineLogId ?? medicineId ?? patientId ?? ''}';
    if (actionType == NotificationActionType.safeZoneExit && isReminder) {
      return '$base|reminder:${minutesOutside ?? ''}';
    }
    if (actionType == NotificationActionType.locationLost) {
      return '$base|${lastSeenAt?.millisecondsSinceEpoch ?? minutesSilent ?? ''}';
    }
    return base;
  }

  /// Verilen kullanıcı [role] değerine göre bildirime tıklandığında gidilecek
  /// `go_router` yolunu hesaplar; uyumsuzsa `null` döndürür.
  String? resolveRouteForRole(String role, {DateTime? now}) {
    if (role == 'caregiver') {
      return switch (actionType) {
        NotificationActionType.safeZoneExit ||
        NotificationActionType.safeZoneReturn ||
        NotificationActionType.locationLost ||
        NotificationActionType.locationRestored ||
        NotificationActionType.emergencySos =>
          patientId != null
              ? '/caregiver/map?patientId=${Uri.encodeQueryComponent(patientId!)}'
              : '/caregiver/map',
        NotificationActionType.medicationMissed =>
          _resolveCaregiverMissedMedicationRoute(now: now),
        NotificationActionType.roleUpdated ||
        NotificationActionType.careTeamJoined => '/caregiver/network',
        NotificationActionType.careTeamRemoved ||
        NotificationActionType.unknown => '/caregiver/dashboard',
        NotificationActionType.networkUpdated ||
        NotificationActionType.medicationReminder => null,
      };
    }

    if (role == 'patient') {
      return switch (actionType) {
        NotificationActionType.medicationReminder => '/patient/medications',
        NotificationActionType.unknown => '/patient/home',
        NotificationActionType.networkUpdated => null,
        _ => null,
      };
    }

    return null;
  }

  /// `MEDICATION_MISSED` push bildiriminde `medicineLogId` ve `patientId`
  /// mevcutsa doğrudan ilgili dozun detay sayfasına yönlendirir.
  ///
  /// Payload tarih içermediği için `scheduledTime` (`HH:mm`) ile mevcut saat
  /// karşılaştırılır: doz saati şu andan büyükse (ör. 23:00 dozu için ertesi
  /// gün 00:00'da tıklanması) bir önceki gün seçilir. Detay ekranı yine de
  /// `fallbackPrevDay=true` ile bir gün öncesini kontrol edip bulamazsa ilaçlar
  /// listesine düşer.
  String _resolveCaregiverMissedMedicationRoute({DateTime? now}) {
    if (medicineLogId != null &&
        medicineLogId!.isNotEmpty &&
        patientId != null &&
        patientId!.isNotEmpty) {
      final referenceNow = (now ?? DateTime.now()).toLocal();
      final targetDate = _estimateMissedDoseDate(referenceNow);
      final dateParam =
          '${targetDate.year}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';

      return '/caregiver/notifications/medication-detail/'
          '${Uri.encodeComponent(medicineLogId!)}'
          '?patientId=${Uri.encodeQueryComponent(patientId!)}'
          '&date=$dateParam'
          '&fallbackPrevDay=true';
    }

    return patientId != null
        ? '/caregiver/medications?patientId=${Uri.encodeQueryComponent(patientId!)}'
        : '/caregiver/medications';
  }

  /// Gece yarısı geçişlerinde kaçırılan dozun hangi güne ait olduğunu
  /// [referenceNow] ile [scheduledTime] değerini karşılaştırarak tahmin eder.
  DateTime _estimateMissedDoseDate(DateTime referenceNow) {
    final timeStr = scheduledTime?.trim();
    if (timeStr != null && timeStr.isNotEmpty) {
      final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(timeStr);
      if (match != null) {
        final hour = int.tryParse(match.group(1)!);
        final minute = int.tryParse(match.group(2)!);
        if (hour != null && minute != null) {
          final scheduledMinutes = hour * 60 + minute;
          final nowMinutes = referenceNow.hour * 60 + referenceNow.minute;
          // Doz saati şu anki saatten büyükse doz bir önceki güne aittir.
          if (scheduledMinutes > nowMinutes) {
            return referenceNow.subtract(const Duration(days: 1));
          }
        }
      }
    }
    return referenceNow;
  }

  /// `Equatable` eşitlik karşılaştırmasında kullanılan alan listesi.
  @override
  List<Object?> get props => [
    actionType,
    rawType,
    patientId,
    patientName,
    zoneName,
    medicineLogId,
    medicineId,
    medicineName,
    scheduledTime,
    alertId,
    memberName,
    change,
    message,
    latitude,
    longitude,
    isReminder,
    minutesOutside,
    lastSeenAt,
    minutesSilent,
    batteryLevel,
    rawData,
  ];
}
