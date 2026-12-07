import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/record_audio_cubit.dart';
import '../cubit/record_audio_state.dart';
import 'audio_preview_card.dart';

class RecordAudioPreviewSection extends StatelessWidget {
  final RecordAudioState state;
  final bool isSubmitting;

  const RecordAudioPreviewSection({
    super.key,
    required this.state,
    required this.isSubmitting,
  });

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RecordAudioCubit>();

    return AudioPreviewCard(
      position: state.previewPosition,
      total: state.previewTotalDuration,
      isPlaying: state.isPreviewPlaying,
      onTogglePlay: isSubmitting ? () {} : cubit.togglePlayPreview,
      onPauseAudio: () async {
        if (cubit.state.isPreviewPlaying) {
          await cubit.togglePlayPreview();
        }
      },
      onPlayAudio: () async {
        if (!cubit.state.isPreviewPlaying) {
          await cubit.togglePlayPreview();
        }
      },
      onSeek: cubit.seekPreview,
      onDiscard: isSubmitting ? () {} : cubit.discardRecording,
    );
  }
}
