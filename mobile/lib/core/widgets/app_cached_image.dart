import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../cache/app_image_cache_manager.dart';

/// Shared network image widget backed by [AppImageCacheManager].
///
/// Sizes decoded images in memory using [width]/[height] and device pixel ratio
/// to prevent high-resolution images from evicting avatars out of memory cache.
class AppCachedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? maxDiskDimension;
  final WidgetBuilder? placeholderBuilder;
  final WidgetBuilder? errorBuilder;

  const AppCachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.maxDiskDimension,
    this.placeholderBuilder,
    this.errorBuilder,
  });

  int? _resolveMemCacheDimension(double? logicalSize, double dpr) {
    if (logicalSize == null || !logicalSize.isFinite || logicalSize <= 0) {
      return null;
    }
    return (logicalSize * dpr).round();
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final memCacheWidth = _resolveMemCacheDimension(width, dpr);
    final memCacheHeight = _resolveMemCacheDimension(height, dpr);

    return CachedNetworkImage(
      imageUrl: imageUrl,
      cacheManager: AppImageCacheManager.instance,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      maxWidthDiskCache: maxDiskDimension,
      maxHeightDiskCache: maxDiskDimension,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      useOldImageOnUrlChange: true,
      errorListener: (error) {
        debugPrint('AppCachedImage error ($imageUrl): $error');
      },
      placeholder: placeholderBuilder != null
          ? (context, _) => placeholderBuilder!(context)
          : null,
      errorWidget: errorBuilder != null
          ? (context, _, _) => errorBuilder!(context)
          : null,
    );
  }
}
