import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sesli anı kayıtları için paylaşımlı disk önbelleği ve kalıcı süre (duration) önbelleği.
///
/// - Disk önbelleği 7 gün geçerlilik ve en fazla 50 ses dosyası ile sınırlıdır;
///   böylece aynı ses kaydı tekrar dinlendiğinde ağdan yeniden indirilmez.
/// - Süre önbelleği (URL -> milisaniye) hem RAM'de hem `SharedPreferences` üzerinde
///   tutulur; uygulama kapatılıp açılsa bile daha önce dinlenen seslerin toplam süresi
///   native player açılmadan anında gösterilir.
class AppAudioCacheManager {
  static const String cacheKey = 'alzheimer_app_audio_cache';
  static const String _durationPrefsKey = 'audio_duration_cache_v1';
  static const int _maxCachedDurations = 200;

  static final CacheManager instance = CacheManager(
    Config(
      cacheKey,
      stalePeriod: const Duration(days: 7),
      maxNrOfCacheObjects: 50,
      repo: JsonCacheInfoRepository(databaseName: cacheKey),
    ),
  );

  static SharedPreferences? _prefs;
  static final LinkedHashMap<String, Duration> _durationCache = LinkedHashMap();

  /// Uygulama açılışında bir kez çağrılarak diskteki süre önbelleğini belleğe yükler.
  static void init(SharedPreferences prefs) {
    _prefs = prefs;
    _durationCache.clear();

    final raw = prefs.getString(_durationPrefsKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        for (final entry in decoded.entries) {
          final ms = entry.value;
          if (ms is int && ms > 0) {
            _durationCache[entry.key] = Duration(milliseconds: ms);
          }
        }
        _trimDurationCache();
      }
    } catch (_) {
      // Bozuk JSON varsa uygulama açılışını engellemeden temiz başla.
      _durationCache.clear();
    }
  }

  /// Testler için bellek içi süre önbelleğini ve SharedPreferences referansını sıfırlar.
  @visibleForTesting
  static void resetForTesting() {
    _prefs = null;
    _durationCache.clear();
  }

  static Duration? getCachedDuration(String? url) {
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final existing = _durationCache.remove(trimmed);
    if (existing != null) {
      // LRU sırasını güncelle: en son erişilen sona alınır.
      _durationCache[trimmed] = existing;
    }
    return existing;
  }

  static void cacheDuration(String? url, Duration duration) {
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty || duration <= Duration.zero) {
      return;
    }
    final previous = _durationCache.remove(trimmed);
    _durationCache[trimmed] = duration;
    _trimDurationCache();

    // Süre değişmediyse gereksiz disk yazımı yapma.
    if (previous != duration) {
      unawaited(_persistDurations());
    }
  }

  /// [url] için lokal disk önbelleğindeki dosya yolunu döner; yoksa bir kez indirip önbelleğe alır.
  /// Önbellekleme başarısız olursa `null` döner ve çağıran doğrudan streaming'e düşer.
  static Future<String?> getCachedFilePath(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    try {
      final file = await instance.getSingleFile(trimmed);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  /// Tek bir ses kaydını hem disk önbelleğinden hem de kalıcı süre önbelleğinden siler.
  static Future<void> evictUrl(String? url) async {
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty) return;
    final removed = _durationCache.remove(trimmed);
    if (removed != null) {
      unawaited(_persistDurations());
    }
    try {
      await instance.removeFile(trimmed);
    } catch (_) {
      // Önbellek silme hatası anı silme/yenileme akışını bozmamalı.
    }
  }

  /// Tüm önbelleğe alınmış ses dosyalarını ve süre kayıtlarını temizler (ör. logout sırasında).
  static Future<void> clearAll() async {
    _durationCache.clear();
    try {
      await _prefs?.remove(_durationPrefsKey);
    } catch (_) {}
    try {
      await instance.emptyCache();
    } catch (_) {
      // Logout sırasında disk temizleme hataları yok sayılır.
    }
  }

  static void _trimDurationCache() {
    while (_durationCache.length > _maxCachedDurations) {
      _durationCache.remove(_durationCache.keys.first);
    }
  }

  static Future<void> _persistDurations() async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      final serialized = <String, int>{
        for (final entry in _durationCache.entries)
          entry.key: entry.value.inMilliseconds,
      };
      await prefs.setString(_durationPrefsKey, jsonEncode(serialized));
    } catch (_) {
      // Süre önbelleğinin diske yazılamaması oynatmayı etkilememeli.
    }
  }
}
