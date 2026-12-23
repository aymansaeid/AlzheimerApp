import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Arka plan konum akışının pil ve doğruluk profilini temsil eder.
///
/// Hareketsizlik süresi arttıkça daha düşük güç tüketimli modlara geçilir ve
/// gerçek hareket algılandığında tekrar [active] moduna yükseltilir.
enum TrackingPowerMode {
  /// Uzun süreli hareketsizlikte kullanılan en düşük güç profili.
  deepStationary,

  /// Kısa süreli hareketsizlikte kullanılan dengeli ara güç profili.
  stationary,

  /// Gerçek yürüyüş veya araç hareketinde kullanılan yüksek doğruluklu profil.
  active,
}

/// [AdaptiveLocationTrackerPolicy] tarafından değerlendirilen, platformdan
/// bağımsız hafif konum örneği modelidir.
class LocationSample {
  /// Enlem derecesi.
  final double latitude;

  /// Boylam derecesi.
  final double longitude;

  /// GPS doğruluk yarıçapı (metre); sıfır ise bilinmiyor kabul edilir.
  final double accuracy;

  /// Anlık cihaz hızı (metre/saniye).
  final double speed;

  /// Verilen koordinat, doğruluk ve hız bilgileriyle yeni bir örnek oluşturur.
  const LocationSample({
    required this.latitude,
    required this.longitude,
    this.accuracy = 0.0,
    this.speed = 0.0,
  });

  /// Mesafe hesaplamaları için örneğin `LatLng` karşılığı.
  LatLng get latLng => LatLng(latitude, longitude);
}

/// Bir [LocationSample] örneğinin hareket, doğruluk, backoff ve throttle
/// kurallarına göre değerlendirilmesi sonucu üretilen karar nesnesidir.
class LocationDecision {
  /// Örneğin sunucuya gönderilip gönderilmeyeceği.
  final bool shouldSend;

  /// Değerlendirme sonrası konum akışının geçmesi gereken hedef güç modu.
  final TrackingPowerMode desiredMode;

  /// Örneğin GPS kayması değil gerçek bir hareket olup olmadığı.
  final bool isRealMovement;

  /// Gönderim atlandıysa kısa teknik nedeni (`low_accuracy_drift`, `throttled` vb.).
  final String? skipReason;

  /// Throttle nedeniyle ertelenen gerçek hareketin kuyruktan gönderileceği süre.
  final Duration? trailingFlushDelay;

  /// Değerlendirme kararını tüm ilgili alanlarıyla oluşturur.
  const LocationDecision({
    required this.shouldSend,
    required this.desiredMode,
    required this.isRealMovement,
    this.skipReason,
    this.trailingFlushDelay,
  });
}

/// Pil durumuna duyarlı hareket algılama, iç mekân GPS kayması (drift)
/// filtreleme, hata durumunda exponential backoff, trailing-edge flush ve
/// kademeli heartbeat kurallarını yöneten saf karar motorudur.
///
/// Hem yürüyüş hem de araç/taksi gibi hızlı yer değiştirmeleri yakalayacak
/// eşiklerle yapılandırılır ve doğrudan `geolocator` eklentisine bağımlı değildir.
class AdaptiveLocationTrackerPolicy {
  /// Kabul edilebilir azami GPS hata yarıçapı (metre).
  final double maxAcceptableAccuracyMeters;

  /// Normal pilde gerçek hareket sayılması için gereken asgari mesafe (metre).
  final double minMovementDistanceMeters;

  /// Düşük pilde gerçek hareket sayılması için gereken asgari mesafe (metre).
  final double lowBatteryMinMovementDistanceMeters;

  /// Hareketsiz moddan aktif moda uyanmak için gereken asgari mesafe (metre).
  final double stationaryWakeDistanceMeters;

  /// Araç hızı tespit edildiğinde uyanma için gereken asgari yer değiştirme (metre).
  final double vehicleWakeMinDistanceMeters;

  /// Hata yarıçapı yüksek olsa bile gerçek sıçrama kabul edilen mesafe eşiği (metre).
  final double largeJumpDistanceMeters;

  /// Araç/taksi hareketi kabul edilen asgari hız eşiği (metre/saniye).
  final double vehicleSpeedThresholdMps;

  /// Normal pilde ardışık standart konum gönderimleri arasındaki bekleme süresi.
  final Duration normalSendThrottle;

  /// Normal pilde hızlı/araç hareketinde uygulanan kısa gönderim aralığı.
  final Duration fastSendThrottle;

  /// Düşük pilde ardışık standart konum gönderimleri arasındaki bekleme süresi.
  final Duration lowBatteryNormalSendThrottle;

  /// Düşük pilde hızlı/araç hareketinde uygulanan kısa gönderim aralığı.
  final Duration lowBatteryFastSendThrottle;

  /// İlk başarısız gönderim sonrası uygulanan başlangıç bekleme süresi.
  final Duration initialFailedSendCooldown;

  /// Exponential backoff'un çıkabileceği üst bekleme süresi sınırı.
  final Duration maxFailedSendCooldown;

  /// Hareketsizlik sonrası `stationary` moduna geçiş süresi.
  final Duration stationaryInactivityDuration;

  /// Hareketsizlik sonrası `deepStationary` moduna geçiş süresi.
  final Duration deepStationaryInactivityDuration;

  /// Normal aktif/sabit modlarda periyodik yoklama (heartbeat) aralığı.
  final Duration heartbeatInterval;

  /// Derin hareketsizlik modunda periyodik yoklama (heartbeat) aralığı.
  final Duration deepStationaryHeartbeatInterval;

  /// Düşük pil modunda periyodik yoklama (heartbeat) aralığı.
  final Duration lowBatteryHeartbeatInterval;

  /// Şarj durumu değişim bildirimleri arasındaki titreşim önleme (debounce) süresi.
  final Duration batteryStateDebounce;

  /// Düşük pil profilinin devreye gireceği pil yüzdesi üst sınırı.
  final int lowBatteryThresholdPercent;

  /// İki koordinat arasındaki metre mesafesini hesaplayan yardımcı nesne.
  static const Distance _distance = Distance();

  /// Politikanın o an etkin olduğu güç modu.
  TrackingPowerMode _currentMode = TrackingPowerMode.active;

  /// En son başarılı sunucu gönderiminin zaman damgası.
  DateTime? _lastSuccessfulSendAt;

  /// En son başarısız sunucu gönderiminin zaman damgası.
  DateTime? _lastFailedSendAt;

  /// Gerçek hareketin en son gözlemlendiği zaman damgası.
  DateTime? _lastMovementAt;

  /// Sunucuya en son başarıyla gönderilen konum örneği.
  LocationSample? _lastSentSample;

  /// Sunucuya en son raporlanan şarj durumu (ilk değer taban olarak tutulur).
  bool? _lastReportedCharging;

  /// Şarj değişimi olayının en son gönderildiği zaman damgası.
  DateTime? _lastBatteryEventSentAt;

  /// Üst üste başarısız olan gönderim denemesi sayısı.
  int _consecutiveFailures = 0;

  /// Cihazın bilinen son pil yüzdesi (0-100).
  int? _batteryLevel;

  /// Cihazın bilinen son şarj olma durumu.
  bool? _isCharging;

  /// Varsayılan veya özelleştirilmiş eşiklerle konum takip politikasını başlatır.
  AdaptiveLocationTrackerPolicy({
    this.maxAcceptableAccuracyMeters = 80.0,
    this.minMovementDistanceMeters = 25.0,
    this.lowBatteryMinMovementDistanceMeters = 40.0,
    this.stationaryWakeDistanceMeters = 40.0,
    this.vehicleWakeMinDistanceMeters = 15.0,
    this.largeJumpDistanceMeters = 100.0,
    this.vehicleSpeedThresholdMps = 3.5,
    this.normalSendThrottle = const Duration(seconds: 25),
    this.fastSendThrottle = const Duration(seconds: 15),
    this.lowBatteryNormalSendThrottle = const Duration(seconds: 50),
    this.lowBatteryFastSendThrottle = const Duration(seconds: 30),
    this.initialFailedSendCooldown = const Duration(seconds: 15),
    this.maxFailedSendCooldown = const Duration(minutes: 5),
    this.stationaryInactivityDuration = const Duration(minutes: 4),
    this.deepStationaryInactivityDuration = const Duration(minutes: 20),
    this.heartbeatInterval = const Duration(minutes: 10),
    this.deepStationaryHeartbeatInterval = const Duration(minutes: 15),
    this.lowBatteryHeartbeatInterval = const Duration(minutes: 20),
    this.batteryStateDebounce = const Duration(seconds: 30),
    this.lowBatteryThresholdPercent = 20,
  });

  /// Politikanın mevcut güç modu.
  TrackingPowerMode get currentMode => _currentMode;

  /// Cihazın şarjda değilken düşük pil eşiğinin altında olup olmadığı.
  bool get isLowBatteryMode =>
      _batteryLevel != null &&
      _batteryLevel! <= lowBatteryThresholdPercent &&
      _isCharging != true;

  /// Ardışık hata sayısına göre hesaplanan güncel exponential backoff süresi.
  ///
  /// Süre her hatada ikiye katlanır (en fazla 6 kaydırma) ve
  /// [maxFailedSendCooldown] değeriyle üstten sınırlandırılır.
  Duration get currentFailureBackoff {
    if (_consecutiveFailures <= 0) return Duration.zero;
    // Üstel çarpanı 1..64 aralığında sınırla (2^0 .. 2^6).
    final multiplier = 1 << (_consecutiveFailures - 1).clamp(0, 6);
    final candidate = initialFailedSendCooldown * multiplier;
    return candidate > maxFailedSendCooldown
        ? maxFailedSendCooldown
        : candidate;
  }

  /// Mevcut pil ve güç moduna göre geçerli olan heartbeat (yoklama) aralığı.
  Duration get effectiveHeartbeatInterval {
    if (isLowBatteryMode) return lowBatteryHeartbeatInterval;
    if (_currentMode == TrackingPowerMode.deepStationary) {
      return deepStationaryHeartbeatInterval;
    }
    return heartbeatInterval;
  }

  /// Mevcut güç modunu [mode] değeriyle günceller.
  void setMode(TrackingPowerMode mode) {
    _currentMode = mode;
  }

  /// Pil yüzdesi ve şarj durumunu günceller.
  ///
  /// [isLowBatteryMode] profili değiştiyse `true` döndürür; çağıran katman bu
  /// durumda GPS konum akışını yeni profille yeniden başlatabilir.
  bool updateBatteryState({int? level, bool? isCharging}) {
    final wasLowBattery = isLowBatteryMode;
    if (level != null) {
      _batteryLevel = level;
    }
    if (isCharging != null) {
      _isCharging = isCharging;
    }
    return wasLowBattery != isLowBatteryMode;
  }

  /// Ardışık hata sayacını ve son hata zamanını sıfırlar.
  ///
  /// Genellikle internet bağlantısı geri geldiğinde hemen gönderim yapılabilmesi
  /// için çağrılır.
  void resetFailureBackoff() {
    _consecutiveFailures = 0;
    _lastFailedSendAt = null;
  }

  /// Verilen [sample] konumunun [now] anında gönderilip gönderilmeyeceğine ve
  /// hangi [TrackingPowerMode] profilinin kullanılacağına karar verir.
  ///
  /// [force] değeri `true` ise tüm filtreler atlanıp doğrudan gönderim onaylanır.
  /// Aksi halde sırasıyla şu şartlar kontrol edilir:
  /// - Kaba GPS kayması filtresi (`low_accuracy_drift`)
  /// - Gerçek yürüyüş/araç hareketi tespiti ve hedef güç modu seçimi
  /// - Başarısız gönderim backoff beklemesi (`failure_cooldown`)
  /// - Hareket hızına ve pil moduna göre throttle (`throttled` + `trailingFlushDelay`)
  /// - Hareketsiz tekrar konumların bastırılması (`no_movement`)
  LocationDecision evaluatePosition(
    LocationSample sample,
    DateTime now, {
    bool force = false,
  }) {
    // Son gönderilen örnek varsa aradaki metre mesafesini hesapla.
    final distanceMeters = _lastSentSample == null
        ? null
        : _distance.as(
            LengthUnit.Meter,
            _lastSentSample!.latLng,
            sample.latLng,
          );

    if (force) {
      return LocationDecision(
        shouldSend: true,
        desiredMode: _currentMode,
        isRealMovement: false,
      );
    }

    // Yer değiştirme hem hata yarıçapının %120'sini hem de büyük sıçrama
    // eşiğini aşmıyorsa kaba iç mekân GPS kaymalarını filtrele.
    final isCoarseAccuracy =
        sample.accuracy > 0 && sample.accuracy > maxAcceptableAccuracyMeters;
    final significantJumpThreshold =
        sample.accuracy * 1.2 > largeJumpDistanceMeters
        ? sample.accuracy * 1.2
        : largeJumpDistanceMeters;
    final isSignificantJumpBeyondError =
        distanceMeters != null && distanceMeters >= significantJumpThreshold;

    if (isCoarseAccuracy &&
        _lastSentSample != null &&
        !isSignificantJumpBeyondError) {
      return LocationDecision(
        shouldSend: false,
        desiredMode: _currentMode,
        isRealMovement: false,
        skipReason: 'low_accuracy_drift',
      );
    }

    // Pil durumuna göre geçerli asgari hareket mesafesini seç.
    final effectiveMinMovement = isLowBatteryMode
        ? lowBatteryMinMovementDistanceMeters
        : minMovementDistanceMeters;

    // Hareketsiz moddan uyanma ve araç hızı bayraklarını değerlendir.
    final isWakingFromIdle =
        _currentMode != TrackingPowerMode.active && _lastSentSample != null;
    final hasVehicleSpeed =
        sample.speed >= vehicleSpeedThresholdMps &&
        (distanceMeters == null ||
            distanceMeters >= vehicleWakeMinDistanceMeters);

    // Gerçek hareket kararını mevcut moda göre belirle.
    final bool isRealMovement;
    if (isWakingFromIdle) {
      // Hareketsiz moddayken gürültüyle uyanmamak için hata yarıçapını da hesaba kat.
      final wakeDistance = math.max(
        math.max(effectiveMinMovement, stationaryWakeDistanceMeters),
        sample.accuracy * 1.1,
      );
      isRealMovement =
          (distanceMeters != null && distanceMeters >= wakeDistance) ||
          hasVehicleSpeed;
    } else {
      isRealMovement =
          distanceMeters == null ||
          distanceMeters >= effectiveMinMovement ||
          hasVehicleSpeed;
    }

    // Gerçek hareket varsa aktif moda geç; yoksa hareketsizlik süresine göre hedef modu hesapla.
    final TrackingPowerMode desiredMode;
    if (isRealMovement) {
      _lastMovementAt = now;
      desiredMode = TrackingPowerMode.active;
    } else {
      desiredMode = evaluateIdleMode(now);
    }

    // Önceki hata nedeniyle aktif bir backoff süresi varsa gönderimi ertele.
    final backoff = currentFailureBackoff;
    if (_lastFailedSendAt != null &&
        backoff > Duration.zero &&
        now.difference(_lastFailedSendAt!) < backoff) {
      return LocationDecision(
        shouldSend: false,
        desiredMode: desiredMode,
        isRealMovement: isRealMovement,
        skipReason: 'failure_cooldown',
      );
    }

    // Başarılı son gönderimden sonra throttle süresi dolmadıysa beklet.
    if (_lastSuccessfulSendAt != null) {
      final isFastMovement =
          hasVehicleSpeed ||
          (distanceMeters != null && distanceMeters >= largeJumpDistanceMeters);
      final requiredThrottle = isLowBatteryMode
          ? (isFastMovement
                ? lowBatteryFastSendThrottle
                : lowBatteryNormalSendThrottle)
          : (isFastMovement ? fastSendThrottle : normalSendThrottle);
      final elapsed = now.difference(_lastSuccessfulSendAt!);
      if (elapsed < requiredThrottle) {
        final rawRemaining = requiredThrottle - elapsed;
        // Kalan süreyi en az 1 saniye olarak kelepçele.
        final remaining = rawRemaining < const Duration(seconds: 1)
            ? const Duration(seconds: 1)
            : rawRemaining;
        return LocationDecision(
          shouldSend: false,
          desiredMode: desiredMode,
          isRealMovement: isRealMovement,
          skipReason: 'throttled',
          // Gerçek hareket kaybolmasın diye throttle bitiminde kuyruktan gönderim planla.
          trailingFlushDelay: isRealMovement ? remaining : null,
        );
      }
    }

    // Daha önce konum gönderildiyse ve gerçek hareket yoksa gereksiz ağ çağrısını atla.
    if (!isRealMovement && _lastSentSample != null) {
      return LocationDecision(
        shouldSend: false,
        desiredMode: desiredMode,
        isRealMovement: false,
        skipReason: 'no_movement',
      );
    }

    return LocationDecision(
      shouldSend: true,
      desiredMode: desiredMode,
      isRealMovement: isRealMovement,
    );
  }

  /// Son gerçek hareketten bu yana geçen [now] süresine göre hedef
  /// hareketsiz güç modunu hesaplar.
  TrackingPowerMode evaluateIdleMode(DateTime now) {
    if (_lastMovementAt == null) return _currentMode;
    final idle = now.difference(_lastMovementAt!);
    if (idle >= deepStationaryInactivityDuration) {
      return TrackingPowerMode.deepStationary;
    }
    if (idle >= stationaryInactivityDuration) {
      return TrackingPowerMode.stationary;
    }
    return _currentMode;
  }

  /// Akış [TrackingPowerMode.active] modundayken yeterli hareketsizlik süresi
  /// dolup düşük güç moduna düşülmesi gerekip gerekmediğini döndürür.
  bool shouldDowngradeToStationary(DateTime now) {
    return _currentMode == TrackingPowerMode.active &&
        evaluateIdleMode(now) != TrackingPowerMode.active;
  }

  /// Son başarılı gönderimden bu yana [effectiveHeartbeatInterval] kadar süre
  /// geçtiyse düşük güçte periyodik yoklama (heartbeat) gönderilmesini onaylar.
  ///
  /// Aktif bir hata backoff penceresi varsa `false` döndürür.
  bool shouldSendHeartbeat(DateTime now) {
    final backoff = currentFailureBackoff;
    if (_lastFailedSendAt != null &&
        backoff > Duration.zero &&
        now.difference(_lastFailedSendAt!) < backoff) {
      return false;
    }
    return _lastSuccessfulSendAt == null ||
        now.difference(_lastSuccessfulSendAt!) >= effectiveHeartbeatInterval;
  }

  /// İlk taban değer kaydedildikten sonra şarj durumu gerçekten tersine
  /// döndüyse ve [batteryStateDebounce] süresi dolduysa `true` döndürür.
  bool shouldSendBatteryStateChange({
    required bool isCharging,
    required DateTime now,
  }) {
    // İlk olay yalnızca başlangıç referansı olarak saklanır, gönderim tetiklemez.
    if (_lastReportedCharging == null) {
      _lastReportedCharging = isCharging;
      return false;
    }
    if (_lastReportedCharging == isCharging) {
      return false;
    }
    if (_lastBatteryEventSentAt != null &&
        now.difference(_lastBatteryEventSentAt!) < batteryStateDebounce) {
      return false;
    }
    return true;
  }

  /// Başarılı gönderim sonrası hata sayacını sıfırlar ve referans [sample],
  /// zaman damgası [now] ile pil bilgilerini günceller.
  ///
  /// Gönderim bir şarj değişimi olayından tetiklendiyse [fromBatteryEvent]
  /// `true` geçilir ve debounce zaman damgası güncellenir.
  void markSendSucceeded(
    DateTime now, {
    required LocationSample sample,
    int? batteryLevel,
    bool? isCharging,
    bool fromBatteryEvent = false,
  }) {
    _consecutiveFailures = 0;
    _lastFailedSendAt = null;
    _lastSuccessfulSendAt = now;
    _lastSentSample = sample;
    _lastMovementAt ??= now;
    if (batteryLevel != null) {
      _batteryLevel = batteryLevel;
    }
    if (isCharging != null) {
      _isCharging = isCharging;
      _lastReportedCharging = isCharging;
    }
    if (fromBatteryEvent) {
      _lastBatteryEventSentAt = now;
    }
  }

  /// Başarısız gönderim sonrası ardışık hata sayacını artırır ve backoff
  /// başlangıç zamanı olarak [now] değerini kaydeder.
  void markSendFailed(DateTime now) {
    _consecutiveFailures++;
    _lastFailedSendAt = now;
  }
}
