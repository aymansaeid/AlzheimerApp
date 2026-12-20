import 'package:material_ui/material_ui.dart';

import '../cubit/record_audio_state.dart';
import 'pusle_record_button.dart';
import 'record_timer_display.dart';

class RecordAudioCaptureSection extends StatelessWidget {
  final RecordStep step;
  final Duration recordDuration;
  final VoidCallback onStartRecording;
  final VoidCallback onPauseRecording;
  final VoidCallback onResumeRecording;
  final VoidCallback onStopRecording;

  const RecordAudioCaptureSection({
    super.key,
    required this.step,
    required this.recordDuration,
    required this.onStartRecording,
    required this.onPauseRecording,
    required this.onResumeRecording,
    required this.onStopRecording,
  });

  @override
  Widget build(BuildContext context) {
    final isRecording = step == RecordStep.recording;
    final isPaused = step == RecordStep.paused;

    return Column(
      children: [
        RecordTimerDisplay(
          duration: recordDuration,
          isRecording: isRecording,
        ),
        const SizedBox(height: 48),
        Center(
          child: PulseRecordButton(
            isRecording: isRecording,
            onTap: () {
              if (step == RecordStep.initial) {
                onStartRecording();
              } else if (isRecording) {
                onPauseRecording();
              } else if (isPaused) {
                onResumeRecording();
              }
            },
          ),
        ),
        const SizedBox(height: 36),
        if (isRecording || isPaused) _buildControlsRow(isPaused),
      ],
    );
  }

  Widget _buildControlsRow(bool isPaused) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _pauseResumeButton(isPaused),
        _stopButton(),
      ],
    );
  }

  Widget _pauseResumeButton(bool isPaused) {
    return ElevatedButton.icon(
      icon: Icon(isPaused ? Icons.play_arrow : Icons.pause),
      label: Text(isPaused ? 'Devam Et' : 'Duraklat'),
      onPressed: isPaused ? onResumeRecording : onPauseRecording,
    );
  }

  Widget _stopButton() {
    return ElevatedButton.icon(
      icon: const Icon(Icons.stop),
      label: const Text('Kaydet'),
      onPressed: onStopRecording,
    );
  }
}
