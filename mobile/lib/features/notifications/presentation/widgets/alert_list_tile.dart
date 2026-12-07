import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/alert_entity.dart';

class AlertListTile extends StatelessWidget {
  final AlertEntity alert;
  final bool isMarkingRead;
  final VoidCallback? onTap;
  final VoidCallback? onMarkAsRead;
  final VoidCallback? onDelete;
  final ValueNotifier<String?>? openSwipeAlertId;

  const AlertListTile({
    super.key,
    required this.alert,
    this.isMarkingRead = false,
    this.onTap,
    this.onMarkAsRead,
    this.onDelete,
    this.openSwipeAlertId,
  });

  @override
  Widget build(BuildContext context) {
    if (onDelete == null) {
      return _buildCard(context, onTap: onTap);
    }

    return _SwipeToDeleteTile(
      alertId: alert.id,
      openSwipeAlertId: openSwipeAlertId,
      onDelete: onDelete!,
      cardBuilder: (effectiveOnTap) => _buildCard(
        context,
        onTap: effectiveOnTap,
      ),
      onCardTap: onTap,
    );
  }

  Widget _buildCard(BuildContext context, {VoidCallback? onTap}) {
    final theme = Theme.of(context);
    final isUnread = !alert.isRead;
    final visual = _resolveVisual(alert.alertType, theme);
    final navigationHint = _resolveNavigationHint(alert);

    final Color backgroundColor = isUnread
        ? Color.alphaBlend(
            theme.colorScheme.primaryContainer.withValues(alpha: 0.25),
            theme.colorScheme.surface,
          )
        : theme.colorScheme.surface;
    final Color borderColor = isUnread
        ? theme.colorScheme.primary.withValues(alpha: 0.45)
        : theme.colorScheme.outlineVariant;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: backgroundColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: isUnread ? 1.5 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: visual.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  visual.icon,
                  color: visual.color,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            visual.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: visual.color,
                              fontWeight: isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isMarkingRead)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else if (isUnread) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Yeni',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            onPressed: onMarkAsRead,
                            tooltip: 'Okundu işaretle',
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            icon: Icon(
                              Icons.mark_email_read_outlined,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ] else
                          Icon(
                            Icons.done_all_rounded,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant
                                .withValues(
                                  alpha: 0.55,
                                ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      alert.message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: isUnread
                            ? FontWeight.w600
                            : FontWeight.w400,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _formatTimestamp(alert.sentAt),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (navigationHint != null) ...[
                          Text(
                            navigationHint,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _resolveNavigationHint(AlertEntity alert) {
    if (alert.isSafeZoneAlert ||
        alert.isEmergencyAlert ||
        alert.isLocationLostAlert) {
      return 'Haritada gör';
    }
    if (alert.isMedicationAlert) return 'İlacı gör';
    return null;
  }

  _AlertVisual _resolveVisual(int alertType, ThemeData theme) {
    switch (alertType) {
      case 0:
        return _AlertVisual(
          icon: Icons.location_off_rounded,
          color: theme.colorScheme.error,
          label: 'Güvenli Bölge İhlali',
        );
      case 2:
        return _AlertVisual(
          icon: Icons.medication_rounded,
          color: theme.appColors.warning,
          label: 'İlaç Kaçırıldı',
        );
      case 3:
        return _AlertVisual(
          icon: Icons.sos_rounded,
          color: theme.colorScheme.error,
          label: 'Acil Durum (SOS)',
        );
      case 5:
        return _AlertVisual(
          icon: Icons.location_disabled_rounded,
          color: theme.appColors.warning,
          label: 'Konum Alınamıyor',
        );
      default:
        return _AlertVisual(
          icon: Icons.notifications_active_rounded,
          color: theme.colorScheme.primary,
          label: 'Sistem Bildirimi',
        );
    }
  }

  String _formatTimestamp(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inSeconds < 60 && !diff.isNegative) {
      return 'Az önce';
    }
    if (diff.inMinutes < 60 && !diff.isNegative) {
      return '${diff.inMinutes} dk önce';
    }
    if (diff.inHours < 24 && !diff.isNegative) {
      return '${diff.inHours} saat önce';
    }
    return DateFormat('dd.MM.yyyy HH:mm').format(dateTime);
  }
}

class _AlertVisual {
  final IconData icon;
  final Color color;
  final String label;

  const _AlertVisual({
    required this.icon,
    required this.color,
    required this.label,
  });
}

class _SwipeToDeleteTile extends StatefulWidget {
  final String alertId;
  final ValueNotifier<String?>? openSwipeAlertId;
  final VoidCallback onDelete;
  final VoidCallback? onCardTap;
  final Widget Function(VoidCallback? effectiveOnTap) cardBuilder;

  const _SwipeToDeleteTile({
    required this.alertId,
    required this.onDelete,
    required this.cardBuilder,
    this.openSwipeAlertId,
    this.onCardTap,
  });

  @override
  State<_SwipeToDeleteTile> createState() => _SwipeToDeleteTileState();
}

class _SwipeToDeleteTileState extends State<_SwipeToDeleteTile>
    with SingleTickerProviderStateMixin {
  static const double _actionRevealWidth = 92.0;
  static const double _openThreshold = 42.0;
  static const double _fullSwipeRatio = 0.55;

  late final AnimationController _controller;
  Animation<double>? _animation;

  double _dragOffset = 0.0;
  bool _passedFullSwipeThreshold = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(_onAnimationTick);
    widget.openSwipeAlertId?.addListener(_onOpenSwipeChanged);
  }

  @override
  void didUpdateWidget(covariant _SwipeToDeleteTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openSwipeAlertId != widget.openSwipeAlertId) {
      oldWidget.openSwipeAlertId?.removeListener(_onOpenSwipeChanged);
      widget.openSwipeAlertId?.addListener(_onOpenSwipeChanged);
    }
  }

  @override
  void dispose() {
    widget.openSwipeAlertId?.removeListener(_onOpenSwipeChanged);
    _controller.removeListener(_onAnimationTick);
    _controller.dispose();
    super.dispose();
  }

  void _onAnimationTick() {
    if (!mounted || _animation == null) return;
    setState(() {
      _dragOffset = _animation!.value;
    });
  }

  void _onOpenSwipeChanged() {
    if (!mounted || _isDeleting) return;
    final openId = widget.openSwipeAlertId?.value;
    if (openId != widget.alertId && _dragOffset < 0) {
      _animateTo(0.0);
    }
  }

  void _animateTo(double target, {Duration? duration}) {
    _controller.stop();
    if (duration != null) {
      _controller.duration = duration;
    } else {
      _controller.duration = const Duration(milliseconds: 200);
    }
    _animation = Tween<double>(begin: _dragOffset, end: target).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward(from: 0.0);
  }

  void _close() {
    if (widget.openSwipeAlertId?.value == widget.alertId) {
      widget.openSwipeAlertId?.value = null;
    }
    _passedFullSwipeThreshold = false;
    _animateTo(0.0);
  }

  void _triggerDelete(double tileWidth) {
    if (_isDeleting) return;
    _isDeleting = true;
    if (widget.openSwipeAlertId?.value == widget.alertId) {
      widget.openSwipeAlertId?.value = null;
    }
    _controller.stop();
    _controller.duration = const Duration(milliseconds: 180);
    _animation = Tween<double>(begin: _dragOffset, end: -tileWidth).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward(from: 0.0).whenCompleteOrCancel(() {
      if (mounted) {
        widget.onDelete();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width;

        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              if (_dragOffset < 0)
                Positioned.fill(
                  child: Container(
                    color: theme.colorScheme.error,
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _triggerDelete(tileWidth),
                      child: SizedBox(
                        width: _actionRevealWidth,
                        height: double.infinity,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: _passedFullSwipeThreshold ? 1.15 : 1.0,
                              duration: const Duration(milliseconds: 140),
                              child: Icon(
                                _passedFullSwipeThreshold
                                    ? Icons.delete_rounded
                                    : Icons.delete_outline_rounded,
                                color: theme.colorScheme.onError,
                                size: 24,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Sil',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onError,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                onHorizontalDragStart: _isDeleting
                    ? null
                    : (_) {
                        _controller.stop();
                        widget.openSwipeAlertId?.value = widget.alertId;
                      },
                onHorizontalDragUpdate: _isDeleting
                    ? null
                    : (details) {
                        if (_dragOffset == 0 && details.delta.dx > 0) {
                          return;
                        }
                        final nextOffset = (_dragOffset + details.delta.dx)
                            .clamp(-tileWidth, 0.0);
                        final nowPassed =
                            nextOffset.abs() >= tileWidth * _fullSwipeRatio;
                        if (nowPassed != _passedFullSwipeThreshold) {
                          if (nowPassed) {
                            HapticFeedback.mediumImpact();
                          } else {
                            HapticFeedback.lightImpact();
                          }
                        }
                        setState(() {
                          _dragOffset = nextOffset;
                          _passedFullSwipeThreshold = nowPassed;
                        });
                      },
                onHorizontalDragEnd: _isDeleting
                    ? null
                    : (details) {
                        final velocity = details.primaryVelocity ?? 0.0;
                        if (_dragOffset.abs() >= tileWidth * _fullSwipeRatio ||
                            (velocity < -900 && _dragOffset.abs() > 56)) {
                          _triggerDelete(tileWidth);
                        } else if (_dragOffset.abs() >= _openThreshold ||
                            (velocity < -300 && _dragOffset < -12)) {
                          _passedFullSwipeThreshold = false;
                          widget.openSwipeAlertId?.value = widget.alertId;
                          _animateTo(-_actionRevealWidth);
                        } else {
                          _close();
                        }
                      },
                onHorizontalDragCancel: _isDeleting
                    ? null
                    : () {
                        if (_dragOffset.abs() >= _openThreshold) {
                          _passedFullSwipeThreshold = false;
                          widget.openSwipeAlertId?.value = widget.alertId;
                          _animateTo(-_actionRevealWidth);
                        } else {
                          _close();
                        }
                      },
                child: Transform.translate(
                  offset: Offset(_dragOffset, 0),
                  child: widget.cardBuilder(
                    _dragOffset < -1 ? _close : widget.onCardTap,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
