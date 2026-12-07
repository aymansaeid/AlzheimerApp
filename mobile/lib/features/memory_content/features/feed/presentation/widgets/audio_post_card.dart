import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../../../../core/cache/app_audio_cache_manager.dart';
import '../../../../../../core/di/injection.dart';
import '../../../../../../core/services/feed_audio_coordinator.dart';
import '../../../../../../core/theme/app_theme.dart';
import '../../domain/entities/memory_content.dart';
import 'post_header_widget.dart';

class AudioPostCard extends StatefulWidget {
  final MemoryContent memory;
  final Duration? audioDuration;
  final bool canDelete;
  final VoidCallback? onDelete;
  final VoidCallback? onAuthorTap;

  const AudioPostCard({
    super.key,
    required this.memory,
    this.audioDuration,
    this.canDelete = false,
    this.onDelete,
    this.onAuthorTap,
  });

  @override
  State<AudioPostCard> createState() => _AudioPostCardState();
}

class _AudioPostCardState extends State<AudioPostCard> {
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _playerStateSub;
  Future<AudioPlayer?>? _prepareFuture;
  late final FeedAudioCoordinator _coordinator;
  late final String _instanceKey =
      '${widget.memory.id}_${identityHashCode(this)}';
  late final Key _visibilityKey = ValueKey('audio_memory_$_instanceKey');

  Duration? _cachedDuration;
  bool _isPlayPending = false;
  bool _isDragging = false;
  bool _wasPlayingBeforeDrag = false;
  double _dragValue = 0.0;
  Duration _lastDisplayedPosition = Duration.zero;

  @override
  void initState() {
    super.initState();
    _coordinator = getIt<FeedAudioCoordinator>();
    _cachedDuration =
        widget.audioDuration ??
        AppAudioCacheManager.getCachedDuration(widget.memory.fileUrl);
    unawaited(_preparePlayer());
  }

  Future<AudioPlayer?> _preparePlayer() {
    final existing = _player;
    if (existing != null) {
      _coordinator.touchLoadedPlayer(_instanceKey);
      return Future.value(existing);
    }
    if (_prepareFuture != null) {
      return _prepareFuture!;
    }
    final future = _loadPlayerInternal().whenComplete(() {
      _prepareFuture = null;
    });
    _prepareFuture = future;
    return future;
  }

  Future<AudioPlayer?> _loadPlayerInternal() async {
    final url = widget.memory.fileUrl.trim();
    if (url.isEmpty) return null;

    final isRemote = url.startsWith('http://') || url.startsWith('https://');
    final player = AudioPlayer();

    try {
      String? cachedPath;
      if (isRemote) {
        cachedPath = await AppAudioCacheManager.getCachedFilePath(url);
      }

      if (!mounted) {
        await player.dispose();
        return null;
      }

      if (cachedPath != null) {
        await player.setFilePath(cachedPath);
      } else if (isRemote) {
        await player.setUrl(url);
      } else {
        await player.setFilePath(url);
      }

      if (!mounted) {
        await player.dispose();
        return null;
      }

      final loadedDuration = player.duration;
      if (loadedDuration != null && loadedDuration > Duration.zero) {
        _cachedDuration = loadedDuration;
        AppAudioCacheManager.cacheDuration(url, loadedDuration);
      }

      _player = player;
      _playerStateSub = player.playerStateStream.listen((state) async {
        if (state.processingState == ProcessingState.completed) {
          await player.pause();
          await player.seek(Duration.zero);
          _lastDisplayedPosition = Duration.zero;
          _coordinator.pause(widget.memory.id);
          if (mounted) {
            setState(() {
              _isDragging = false;
              _dragValue = 0.0;
            });
          }
        }
      });

      _coordinator.registerLoadedPlayer(
        instanceKey: _instanceKey,
        postId: widget.memory.id,
        onEvict: _evictPlayer,
      );

      if (mounted) {
        setState(() {});
      }
      return player;
    } catch (_) {
      await player.dispose();
      return null;
    }
  }

  void _evictPlayer() {
    final player = _player;
    if (player == null || player.playing) return;
    _playerStateSub?.cancel();
    _playerStateSub = null;
    _player = null;
    unawaited(player.dispose());
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _onPlayPausePressed({
    required bool isPlaying,
    required bool isCompleted,
    required Duration total,
  }) async {
    if (_isPlayPending) return;

    final existing = _player;
    if (existing != null && isPlaying) {
      await existing.pause();
      _coordinator.pause(widget.memory.id);
      return;
    }

    _coordinator.claimPlayback(widget.memory.id);

    AudioPlayer? player = _player;
    if (player == null) {
      if (mounted) {
        setState(() => _isPlayPending = true);
      }
      player = await _preparePlayer();
      if (mounted) {
        setState(() => _isPlayPending = false);
      }
    }

    if (player == null ||
        !mounted ||
        !_coordinator.isActive(widget.memory.id)) {
      return;
    }

    _coordinator.attachPlayer(widget.memory.id, player);
    final effectiveTotal =
        widget.audioDuration ?? player.duration ?? _cachedDuration ?? total;

    if (isCompleted ||
        (player.duration != null &&
            effectiveTotal > Duration.zero &&
            player.position >=
                effectiveTotal - const Duration(milliseconds: 50))) {
      await player.seek(Duration.zero);
      _lastDisplayedPosition = Duration.zero;
    }

    if (mounted && _coordinator.isActive(widget.memory.id)) {
      unawaited(player.play());
    }
  }

  @override
  void dispose() {
    _coordinator.unregisterLoadedPlayer(_instanceKey);
    _playerStateSub?.cancel();
    _coordinator.pause(widget.memory.id);
    _player?.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    final total =
        widget.audioDuration ??
        player?.duration ??
        _cachedDuration ??
        Duration.zero;
    final totalMs = total.inMilliseconds.toDouble();
    final maxMs = totalMs > 0 ? totalMs : 1.0;
    final createdAt =
        DateTime.tryParse(widget.memory.createdAt) ?? DateTime.now();
    final displayName =
        (widget.memory.uploaderName != null &&
            widget.memory.uploaderName!.isNotEmpty)
        ? widget.memory.uploaderName!
        : (widget.memory.relationship.isNotEmpty
              ? widget.memory.relationship
              : 'Yakını');

    return VisibilityDetector(
      key: _visibilityKey,
      onVisibilityChanged: (info) {
        final activePlayer = _player;
        if (info.visibleFraction == 0.0 &&
            activePlayer != null &&
            activePlayer.playing) {
          activePlayer.pause();
          _coordinator.pause(widget.memory.id);
        }
      },
      child: Card(
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        elevation: 0,
        shape: AppCardStyles.surfaceShape(context),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PostHeaderWidget(
              userName: displayName,
              userProfilePhotoUrl: widget.memory.uploaderProfilePhotoUrl,
              relationship: widget.memory.relationship,
              createdAt: createdAt,
              canDelete: widget.canDelete,
              onDelete: widget.onDelete,
              onProfileTap: widget.onAuthorTap,
            ),
            const Divider(height: 1, thickness: 0.5),
            Padding(
              padding: const EdgeInsets.only(
                left: 12,
                right: 12,
                top: 16,
                bottom: 4,
              ),
              child: player == null
                  ? _buildStandbyControls(context, total, totalMs, maxMs)
                  : StreamBuilder<PlayerState>(
                      stream: player.playerStateStream,
                      builder: (context, snapshot) {
                        final isPlaying = snapshot.data?.playing ?? false;
                        final isCompleted =
                            snapshot.data?.processingState ==
                            ProcessingState.completed;

                        return Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: AppSizes.audioPlayButtonRadius,
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.primaryContainer,
                                  child: IconButton(
                                    icon: Icon(
                                      (isPlaying && !_isDragging)
                                          ? Icons.pause
                                          : Icons.play_arrow,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onPrimaryContainer,
                                    ),
                                    onPressed: () => _onPlayPausePressed(
                                      isPlaying: isPlaying,
                                      isCompleted: isCompleted,
                                      total: total,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: StreamBuilder<Duration>(
                                    stream: player.positionStream,
                                    builder: (context, posSnap) {
                                      final position =
                                          posSnap.data ?? Duration.zero;
                                      if (position >= _lastDisplayedPosition) {
                                        _lastDisplayedPosition = position;
                                      }
                                      final posMs = _lastDisplayedPosition
                                          .inMilliseconds
                                          .toDouble();

                                      final safeCurrent = totalMs > 0
                                          ? posMs.clamp(0.0, maxMs)
                                          : 0.0;

                                      final current = _isDragging
                                          ? _dragValue
                                          : safeCurrent;

                                      return SliderTheme(
                                        data: SliderTheme.of(context).copyWith(
                                          trackHeight: 3,
                                          thumbShape:
                                              const RoundSliderThumbShape(
                                                enabledThumbRadius: 6,
                                              ),
                                          overlayShape:
                                              const RoundSliderOverlayShape(
                                                overlayRadius: 12,
                                              ),
                                        ),
                                        child: Slider(
                                          value: current,
                                          max: maxMs,
                                          onChangeStart: (val) {
                                            _wasPlayingBeforeDrag =
                                                player.playing;
                                            _isDragging = true;
                                            _dragValue = val;
                                            if (_wasPlayingBeforeDrag) {
                                              player.pause();
                                            }
                                            setState(() {});
                                          },
                                          onChanged: (val) {
                                            setState(() {
                                              _dragValue = val;
                                            });
                                          },
                                          onChangeEnd: (val) async {
                                            final target = Duration(
                                              milliseconds: val.toInt(),
                                            );
                                            await player.seek(target);
                                            _lastDisplayedPosition = target;

                                            if (mounted) {
                                              setState(() {
                                                _isDragging = false;
                                              });
                                            }

                                            if (_wasPlayingBeforeDrag &&
                                                mounted) {
                                              _coordinator.claimPlayback(
                                                widget.memory.id,
                                              );
                                              _coordinator.attachPlayer(
                                                widget.memory.id,
                                                player,
                                              );
                                              if (_coordinator.isActive(
                                                widget.memory.id,
                                              )) {
                                                unawaited(player.play());
                                              }
                                            }
                                          },
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                right: 12,
                                top: 2,
                                bottom: 4,
                              ),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: StreamBuilder<Duration>(
                                  stream: player.positionStream,
                                  builder: (context, posSnap) {
                                    final currentDuration = _isDragging
                                        ? Duration(
                                            milliseconds: _dragValue.toInt(),
                                          )
                                        : (posSnap.data ??
                                              _lastDisplayedPosition);
                                    final displayedDuration =
                                        currentDuration >=
                                            _lastDisplayedPosition
                                        ? currentDuration
                                        : _lastDisplayedPosition;
                                    return Text(
                                      '${_formatDuration(displayedDuration)} / ${_formatDuration(total)}',
                                      style: AppTextStyles.metaCaption(context),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStandbyControls(
    BuildContext context,
    Duration total,
    double totalMs,
    double maxMs,
  ) {
    final theme = Theme.of(context);
    final posMs = _lastDisplayedPosition.inMilliseconds.toDouble();
    final safeCurrent = totalMs > 0 ? posMs.clamp(0.0, maxMs) : 0.0;
    final current = _isDragging ? _dragValue : safeCurrent;
    final displayedDuration = _isDragging
        ? Duration(milliseconds: _dragValue.toInt())
        : _lastDisplayedPosition;

    return Column(
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: AppSizes.audioPlayButtonRadius,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: _isPlayPending
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    )
                  : IconButton(
                      icon: Icon(
                        Icons.play_arrow,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                      onPressed: widget.memory.fileUrl.isEmpty
                          ? null
                          : () => _onPlayPausePressed(
                              isPlaying: false,
                              isCompleted: false,
                              total: total,
                            ),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 12,
                  ),
                ),
                child: Slider(
                  value: current,
                  max: maxMs,
                  onChangeStart: totalMs <= 0
                      ? null
                      : (val) {
                          setState(() {
                            _isDragging = true;
                            _dragValue = val;
                          });
                        },
                  onChanged: totalMs <= 0
                      ? null
                      : (val) {
                          setState(() => _dragValue = val);
                        },
                  onChangeEnd: totalMs <= 0
                      ? null
                      : (val) async {
                          final target = Duration(milliseconds: val.toInt());
                          _lastDisplayedPosition = target;
                          final loaded = await _preparePlayer();
                          if (loaded != null) {
                            await loaded.seek(target);
                          }
                          if (mounted) {
                            setState(() => _isDragging = false);
                          }
                        },
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12, top: 2, bottom: 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${_formatDuration(displayedDuration)} / ${_formatDuration(total)}',
              style: AppTextStyles.metaCaption(context),
            ),
          ),
        ),
      ],
    );
  }
}
