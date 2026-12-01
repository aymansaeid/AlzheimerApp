import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Shared disk cache manager and lightweight in-memory duration cache for
/// voice memory recordings.
///
/// Configured with a 7-day stale period and a maximum of 50 cached files so
/// audio posts open instantly across feed refreshes and app restarts without
/// re-downloading from the network.
class AppAudioCacheManager {
  static const String cacheKey = 'alzheimer_app_audio_cache';

  static final CacheManager instance = CacheManager(
    Config(
      cacheKey,
      stalePeriod: const Duration(days: 7),
      maxNrOfCacheObjects: 50,
      repo: JsonCacheInfoRepository(databaseName: cacheKey),
    ),
  );

  static final Map<String, Duration> _durationCache = {};

  static Duration? getCachedDuration(String? url) {
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return _durationCache[trimmed];
  }

  static void cacheDuration(String? url, Duration duration) {
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty || duration <= Duration.zero) {
      return;
    }
    _durationCache[trimmed] = duration;
  }

  /// Returns a local cached file path for [url], downloading it once if needed.
  /// Returns `null` if caching fails so callers can fall back to streaming.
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

  /// Evicts a single audio [url] from both disk cache and duration cache.
  static Future<void> evictUrl(String? url) async {
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty) return;
    _durationCache.remove(trimmed);
    try {
      await instance.removeFile(trimmed);
    } catch (_) {
      // Cache eviction failure should never block memory deletion or refresh.
    }
  }

  /// Clears all cached audio files and duration entries (e.g. on logout).
  static Future<void> clearAll() async {
    _durationCache.clear();
    try {
      await instance.emptyCache();
    } catch (_) {
      // Ignore disk cache clear errors during logout.
    }
  }
}
