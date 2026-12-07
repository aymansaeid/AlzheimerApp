import 'package:material_ui/material_ui.dart';

class MapInitialLoadingView extends StatelessWidget {
  const MapInitialLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colorScheme.surfaceContainerLowest,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _progressIndicator(),
            const SizedBox(height: 16),
            _loadingText(context, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _progressIndicator() {
    return const CircularProgressIndicator();
  }

  Widget _loadingText(BuildContext context, ColorScheme colorScheme) {
    return Text(
      'Harita hazırlanıyor...',
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }
}
