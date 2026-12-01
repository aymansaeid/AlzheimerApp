import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Shared disk and memory image cache manager for network images.
///
/// Configured with a 7-day stale period and a maximum of 50 cached objects.
/// Caches original compressed network assets directly without disk PNG
/// re-encoding so zoom previews keep full resolution and [evictUrl] removes
/// the exact cached entry.
class AppImageCacheManager extends CacheManager with ImageCacheManager {
  static const String cacheKey = 'alzheimer_app_image_cache';

  AppImageCacheManager._()
    : super(
        Config(
          cacheKey,
          stalePeriod: const Duration(days: 7),
          maxNrOfCacheObjects: 50,
          repo: JsonCacheInfoRepository(databaseName: cacheKey),
        ),
      );

  static final AppImageCacheManager instance = AppImageCacheManager._();

  /// Evicts a single image [url] from both disk cache and Flutter's memory cache.
  static Future<void> evictUrl(String? url) async {
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty) return;

    try {
      await CachedNetworkImage.evictFromCache(
        trimmed,
        cacheManager: instance,
      );
    } catch (_) {
      // Cache eviction failure should never block profile updates.
    }
  }

  /// Clears all cached images from disk and Flutter's in-memory image cache.
  static Future<void> clearAll() async {
    try {
      await instance.emptyCache();
    } catch (_) {
      // Ignore disk cache clear errors during logout.
    }
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  }
}
