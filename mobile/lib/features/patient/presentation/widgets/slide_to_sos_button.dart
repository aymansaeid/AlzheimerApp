import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mobile/core/theme/app_theme.dart';

/// A slide-to-confirm emergency SOS button to prevent accidental single-tap triggers.
class SlideToSosButton extends StatefulWidget {
  const SlideToSosButton({
    super.key,
    required this.isSendingSos,
    required this.onTriggered,
  });

  final bool isSendingSos;
  final VoidCallback onTriggered;

  @override
  State<SlideToSosButton> createState() => _SlideToSosButtonState();
}

class _SlideToSosButtonState extends State<SlideToSosButton>
    with SingleTickerProviderStateMixin {
  static const double _height = 60.0;
  static const double _trackPadding = 4.0;
  static const double _thumbSize = _height - (_trackPadding * 2);
  static const double _triggerThreshold = 0.85;

  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;
  double _dragOffset = 0.0;
  bool _hasTriggered = false;
  bool _inTriggerZone = false;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        if (_snapAnimation != null) {
          setState(() {
            _dragOffset = _snapAnimation!.value;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant SlideToSosButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reset thumb position once the SOS request finishes.
    if (oldWidget.isSendingSos && !widget.isSendingSos) {
      _hasTriggered = false;
      _inTriggerZone = false;
      _animateTo(0.0);
    }
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _snapAnimation = Tween<double>(
      begin: _dragOffset,
      end: target,
    ).animate(
      CurvedAnimation(parent: _snapController, curve: Curves.easeOutCubic),
    );
    _snapController.forward(from: 0.0);
  }

  void _completeSlide(double maxDrag) {
    if (_hasTriggered) return;
    _hasTriggered = true;
    HapticFeedback.heavyImpact();
    _animateTo(maxDrag);
    widget.onTriggered();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorColor = theme.colorScheme.error;
    final onErrorColor = theme.colorScheme.onError;

    return Semantics(
      button: true,
      enabled: !widget.isSendingSos,
      label: widget.isSendingSos ? 'Gönderiliyor' : 'Acil Durum',
      hint: 'Acil durum bildirimi göndermek için sağa kaydırın',
      onTap: widget.isSendingSos ? null : widget.onTriggered,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxDrag = (constraints.maxWidth - _thumbSize - (_trackPadding * 2))
              .clamp(0.0, double.infinity);
          final progress = maxDrag > 0 ? (_dragOffset / maxDrag).clamp(0.0, 1.0) : 0.0;
          final labelOpacity = (1.0 - (progress * 1.6)).clamp(0.0, 1.0);

          return Container(
            height: _height,
            width: double.infinity,
            decoration: BoxDecoration(
              color: widget.isSendingSos
                  ? errorColor.withValues(alpha: 0.75)
                  : errorColor,
              borderRadius: BorderRadius.circular(_height / 2),
              boxShadow: [
                BoxShadow(
                  color: errorColor.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Center prompt label
                IgnorePointer(
                  child: Opacity(
                    opacity: widget.isSendingSos ? 1.0 : labelOpacity,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: _thumbSize + 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              widget.isSendingSos
                                  ? 'Gönderiliyor...'
                                  : 'Acil Durum için Kaydır',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: onErrorColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (!widget.isSendingSos) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: onErrorColor.withValues(alpha: 0.85),
                              size: 22,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // Draggable thumb
                Positioned(
                  left: _trackPadding +
                      (widget.isSendingSos ? maxDrag : _dragOffset),
                  top: _trackPadding,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: widget.isSendingSos
                        ? null
                        : (_) {
                            _snapController.stop();
                          },
                    onHorizontalDragUpdate: widget.isSendingSos
                        ? null
                        : (details) {
                            if (_hasTriggered) return;
                            final next = (_dragOffset + details.delta.dx)
                                .clamp(0.0, maxDrag);
                            final isNowInZone =
                                maxDrag > 0 && next / maxDrag >= _triggerThreshold;
                            if (isNowInZone && !_inTriggerZone) {
                              HapticFeedback.selectionClick();
                            }
                            setState(() {
                              _dragOffset = next;
                              _inTriggerZone = isNowInZone;
                            });
                          },
                    onHorizontalDragEnd: widget.isSendingSos
                        ? null
                        : (_) {
                            if (_hasTriggered) return;
                            if (maxDrag > 0 &&
                                _dragOffset / maxDrag >= _triggerThreshold) {
                              _completeSlide(maxDrag);
                            } else {
                              _inTriggerZone = false;
                              _animateTo(0.0);
                            }
                          },
                    onHorizontalDragCancel: widget.isSendingSos
                        ? null
                        : () {
                            if (!_hasTriggered) {
                              _inTriggerZone = false;
                              _animateTo(0.0);
                            }
                          },
                    child: Container(
                      width: _thumbSize,
                      height: _thumbSize,
                      decoration: BoxDecoration(
                        color: onErrorColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: theme.appColors.softShadow,
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: widget.isSendingSos
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: errorColor,
                                ),
                              )
                            : Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: errorColor,
                                    width: 2.2,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    '!',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: errorColor,
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
