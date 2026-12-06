import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../cache/app_image_cache_manager.dart';

/// Shared network image widget backed by [AppImageCacheManager].
///
/// Sizes decoded images in memory on a single axis using [width]/[height] and
/// device pixel ratio so non-square images never get squished by
/// [ResizeImagePolicy.exact] while still preventing high-resolution images from
/// evicting avatars out of memory cache.
class AppCachedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final FilterQuality filterQuality;
  final bool disableMemCacheResize;
  final double? cacheWidthHint;
  final WidgetBuilder? placeholderBuilder;
  final WidgetBuilder? errorBuilder;

  const AppCachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.filterQuality = FilterQuality.medium,
    this.disableMemCacheResize = false,
    this.cacheWidthHint,
    this.placeholderBuilder,
    this.errorBuilder,
  });

  /// Resolves single-axis memory cache dimensions so [ResizeImage] preserves
  /// the image's intrinsic aspect ratio and never squishes non-square photos.
  @visibleForTesting
  static (int? width, int? height) resolveMemCacheDimensions({
    double? width,
    double? height,
    required double devicePixelRatio,
    bool disableMemCacheResize = false,
    double? cacheWidthHint,
  }) {
    if (disableMemCacheResize) {
      return (null, null);
    }

    final hasWidth = width != null && width.isFinite && width > 0;
    final hasHeight = height != null && height.isFinite && height > 0;

    if (hasWidth && hasHeight) {
      final target = (math.max(width, height) * devicePixelRatio * 1.5)
          .round()
          .clamp(1, 1024);
      return (target, null);
    }
    if (hasWidth) {
      return ((width * devicePixelRatio).round().clamp(1, 1600), null);
    }
    if (hasHeight) {
      return (null, (height * devicePixelRatio).round().clamp(1, 1600));
    }
    if (cacheWidthHint != null &&
        cacheWidthHint.isFinite &&
        cacheWidthHint > 0) {
      return ((cacheWidthHint * devicePixelRatio).round().clamp(1, 1600), null);
    }
    return (null, null);
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final memDims = resolveMemCacheDimensions(
      width: width,
      height: height,
      devicePixelRatio: dpr,
      disableMemCacheResize: disableMemCacheResize,
      cacheWidthHint: cacheWidthHint,
    );

    return CachedNetworkImage(
      imageUrl: imageUrl,
      cacheManager: AppImageCacheManager.instance,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      filterQuality: filterQuality,
      memCacheWidth: memDims.$1,
      memCacheHeight: memDims.$2,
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
