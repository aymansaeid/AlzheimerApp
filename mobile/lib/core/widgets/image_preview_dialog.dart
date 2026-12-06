import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_cached_image.dart';

/// Full-screen, darkened-backdrop image lightbox with pinch-to-zoom, panning,
/// and double-tap zoom support.
class ImagePreviewDialog extends StatefulWidget {
  final String imageSource;
  final bool isLocalFile;
  final String? caption;

  const ImagePreviewDialog({
    super.key,
    required this.imageSource,
    this.isLocalFile = false,
    this.caption,
  });

  /// Opens the image preview dialog over the root navigator.
  static Future<void> show(
    BuildContext context, {
    required String imageSource,
    bool isLocalFile = false,
    String? caption,
  }) {
    final theme = Theme.of(context);
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierColor: theme.appColors.overlayScrim,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, animation, secondaryAnimation) {
          return ImagePreviewDialog(
            imageSource: imageSource,
            isLocalFile: isLocalFile,
            caption: caption,
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  State<ImagePreviewDialog> createState() => _ImagePreviewDialogState();
}

class _ImagePreviewDialogState extends State<ImagePreviewDialog>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformationController =
      TransformationController();
  final GlobalKey _viewerChildKey = GlobalKey();
  late final AnimationController _animationController;
  Animation<Matrix4>? _zoomAnimation;
  TapDownDetails? _doubleTapDetails;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _animationController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 200),
        )..addListener(() {
          if (_zoomAnimation != null) {
            _transformationController.value = _zoomAnimation!.value;
          }
        });
    _transformationController.addListener(_onTransformChanged);
  }

  @override
  void dispose() {
    _transformationController.removeListener(_onTransformChanged);
    _transformationController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _onTransformChanged() {
    final zoomed = _transformationController.value.getMaxScaleOnAxis() > 1.05;
    if (zoomed != _isZoomed && mounted) {
      setState(() {
        _isZoomed = zoomed;
      });
    }
  }

  void _animateToMatrix(Matrix4 target) {
    _zoomAnimation =
        Matrix4Tween(
          begin: _transformationController.value,
          end: target,
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );
    _animationController.forward(from: 0);
  }

  void _resetZoom() {
    _animateToMatrix(Matrix4.identity());
  }

  void _handleDoubleTap() {
    if (_isZoomed) {
      _resetZoom();
      return;
    }

    final details = _doubleTapDetails;
    if (details == null) return;

    const double scale = 2.5;
    Offset focalPoint = details.localPosition;
    final renderBox =
        _viewerChildKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      focalPoint = renderBox.globalToLocal(details.globalPosition);
    }

    final target = Matrix4.translationValues(
      -focalPoint.dx * (scale - 1),
      -focalPoint.dy * (scale - 1),
      0.0,
    )..multiply(Matrix4.diagonal3Values(scale, scale, 1.0));

    _animateToMatrix(target);
  }

  void _handleBackdropTap() {
    if (!_isZoomed) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildImage() {
    if (widget.isLocalFile) {
      return Image.file(
        File(widget.imageSource),
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      );
    }

    return AppCachedImage(
      imageUrl: widget.imageSource,
      fit: BoxFit.contain,
      disableMemCacheResize: true,
      filterQuality: FilterQuality.high,
      placeholderBuilder: (_) => Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).appColors.onOverlay,
        ),
      ),
      errorBuilder: (_) => Icon(
        Icons.broken_image_outlined,
        color: Theme.of(context).appColors.onOverlayMuted,
        size: 56,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.appColors;
    final caption = widget.caption?.trim();
    final hasCaption = caption != null && caption.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _handleBackdropTap,
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 1.0,
                  maxScale: 5.0,
                  panEnabled: true,
                  scaleEnabled: true,
                  clipBehavior: Clip.none,
                  child: SizedBox.expand(
                    key: _viewerChildKey,
                    child: Center(
                      child: GestureDetector(
                        onTap: () {},
                        onDoubleTapDown: (details) =>
                            _doubleTapDetails = details,
                        onDoubleTap: _handleDoubleTap,
                        child: _buildImage(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_isZoomed)
                        Material(
                          color: appColors.overlaySurface,
                          borderRadius: BorderRadius.circular(24),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: _resetZoom,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.zoom_out_map,
                                    color: appColors.onOverlay,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Sıfırla',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: appColors.onOverlay,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      Tooltip(
                        message: 'Kapat',
                        child: Material(
                          color: appColors.overlaySurface,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.of(context).pop(),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Icon(
                                Icons.close,
                                color: appColors.onOverlay,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hasCaption && !_isZoomed)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: SafeArea(
                  top: false,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: appColors.overlaySurface,
                          borderRadius: AppRadius.lg,
                        ),
                        child: Text(
                          caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: appColors.onOverlay,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
