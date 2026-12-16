import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../../../core/cache/app_audio_cache_manager.dart';
import '../../../../../../core/di/injection.dart';
import '../../../../../../core/services/app_audio_player_service.dart';
import '../../../../../../core/theme/app_theme.dart';
import '../../domain/entities/memory_content.dart';
import 'post_header_widget.dart';

/// Sesli anı kartı.
///
/// Kendi içinde native `AudioPlayer` oluşturmaz; uygulama genelindeki tek
/// [AppAudioPlayerService] örneğini dinleyen saf bir gözlemci (observer) olarak
/// çalışır. Böylece:
/// - `ListView.builder` kartı ekran dışına çıktığında dispose etse bile ses kesilmez.
/// - Kart tekrar ekrana geldiğinde canlı ilerleme ve oynatma durumuyla anında senkron olur.
/// - Yalnızca aktif olan kart pozisyon akışını dinlediği için listedeki diğer kartlar
///   oynatma sırasında gereksiz yere rebuild olmaz.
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
  late final AppAudioPlayerService _audioService;

  bool _isDragging = false;
  bool _wasPlayingBeforeDrag = false;
  double _dragValue = 0.0;

  @override
  void initState() {
    super.initState();
    _audioService = getIt<AppAudioPlayerService>();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Duration _resolveTotalDuration(
    AudioPlaybackTrackState trackState,
    bool isActive,
  ) {
    if (widget.audioDuration != null && widget.audioDuration! > Duration.zero) {
      return widget.audioDuration!;
    }
    if (isActive && trackState.duration > Duration.zero) {
      return trackState.duration;
    }
    return AppAudioCacheManager.getCachedDuration(widget.memory.fileUrl) ??
        Duration.zero;
  }

  Future<void> _onPlayPausePressed({required bool isPlaying}) async {
    if (widget.memory.fileUrl.trim().isEmpty) return;

    if (isPlaying) {
      await _audioService.pauseIfActive(widget.memory.id);
      return;
    }

    await _audioService.playOrResume(
      id: widget.memory.id,
      source: widget.memory.fileUrl,
    );
  }

  @override
  Widget build(BuildContext context) {
    final createdAt =
        DateTime.tryParse(widget.memory.createdAt) ?? DateTime.now();
    final displayName =
        (widget.memory.uploaderName != null &&
            widget.memory.uploaderName!.isNotEmpty)
        ? widget.memory.uploaderName!
        : (widget.memory.relationship.isNotEmpty
              ? widget.memory.relationship
              : 'Yakını');

    return Card(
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
            // Dış dinleyici yalnızca parça değişimi / play / pause / loading
            // anlarında tetiklenir; pozisyon güncellemeleri burada rebuild yapmaz.
            child: ValueListenableBuilder<AudioPlaybackTrackState>(
              valueListenable: _audioService.trackListenable,
              builder: (context, trackState, _) {
                final isActive = trackState.activeId == widget.memory.id;
                final isLoading =
                    isActive &&
                    trackState.status == AudioPlaybackStatus.loading;
                final isPlaying =
                    isActive &&
                    trackState.status == AudioPlaybackStatus.playing;
                final hasError =
                    isActive && trackState.status == AudioPlaybackStatus.error;
                final total = _resolveTotalDuration(trackState, isActive);

                // Yalnızca bu kart aktifse canlı pozisyon akışına bağlan;
                // pasif kartlar kendi saklı pozisyonunu statik olarak gösterir.
                if (isActive) {
                  return ValueListenableBuilder<Duration>(
                    valueListenable: _audioService.positionListenable,
                    builder: (context, livePosition, _) {
                      return _buildControls(
                        context: context,
                        position: livePosition,
                        total: total,
                        isPlaying: isPlaying,
                        isLoading: isLoading,
                        hasError: hasError,
                        errorMessage: trackState.errorMessage,
                      );
                    },
                  );
                }

                final savedPosition = _audioService.savedPositionFor(
                  widget.memory.id,
                );
                return _buildControls(
                  context: context,
                  position: savedPosition,
                  total: total,
                  isPlaying: false,
                  isLoading: false,
                  hasError: false,
                  errorMessage: null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls({
    required BuildContext context,
    required Duration position,
    required Duration total,
    required bool isPlaying,
    required bool isLoading,
    required bool hasError,
    required String? errorMessage,
  }) {
    final theme = Theme.of(context);
    final totalMs = total.inMilliseconds.toDouble();
    final maxMs = totalMs > 0 ? totalMs : 1.0;
    final posMs = position.inMilliseconds.toDouble();
    final safeCurrent = totalMs > 0 ? posMs.clamp(0.0, maxMs) : 0.0;
    final current = _isDragging ? _dragValue.clamp(0.0, maxMs) : safeCurrent;
    final displayedDuration = _isDragging
        ? Duration(milliseconds: current.toInt())
        : position;
    final totalLabel = total > Duration.zero ? _formatDuration(total) : '--:--';

    return Column(
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: AppSizes.audioPlayButtonRadius,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: isLoading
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
                        (isPlaying && !_isDragging)
                            ? Icons.pause
                            : Icons.play_arrow,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                      onPressed: widget.memory.fileUrl.trim().isEmpty
                          ? null
                          : () => _onPlayPausePressed(isPlaying: isPlaying),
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
                          _wasPlayingBeforeDrag = isPlaying;
                          _isDragging = true;
                          _dragValue = val;
                          if (_wasPlayingBeforeDrag) {
                            unawaited(
                              _audioService.pauseIfActive(widget.memory.id),
                            );
                          }
                          setState(() {});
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
                          await _audioService.seek(widget.memory.id, target);
                          if (mounted) {
                            setState(() => _isDragging = false);
                          }
                          if (_wasPlayingBeforeDrag && mounted) {
                            await _audioService.playOrResume(
                              id: widget.memory.id,
                              source: widget.memory.fileUrl,
                            );
                          }
                        },
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12, top: 2, bottom: 4),
          child: Row(
            mainAxisAlignment: hasError
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.end,
            children: [
              if (hasError && errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(left: 52),
                  child: Text(
                    errorMessage,
                    style: AppTextStyles.metaCaption(
                      context,
                    )?.copyWith(color: theme.colorScheme.error),
                  ),
                ),
              Text(
                '${_formatDuration(displayedDuration)} / $totalLabel',
                style: AppTextStyles.metaCaption(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
