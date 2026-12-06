import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';

class RecordTimerDisplay extends StatelessWidget {
  final Duration duration;
  final bool isRecording;

  const RecordTimerDisplay({
    super.key,
    required this.duration,
    required this.isRecording,
  });

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recordingColor = theme.appColors.recording;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isRecording) ...[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: recordingColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              _format(duration),
              style: theme.textTheme.displayLarge?.copyWith(
                fontSize: 44,
                fontWeight: FontWeight.w300,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isRecording ? 'Kayıt Yapılıyor...' : 'Kayda Hazır',
          style: theme.textTheme.labelMedium?.copyWith(
            color: isRecording
                ? recordingColor
                : theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
