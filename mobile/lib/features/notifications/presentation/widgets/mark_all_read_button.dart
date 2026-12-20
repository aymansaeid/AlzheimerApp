import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class MarkAllReadButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;

  const MarkAllReadButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Center(
          child: ElevatedButton.icon(
            onPressed: isLoading ? null : onPressed,
            style: AppButtonStyles.stadiumPrimaryElevated(context),
            icon: isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.onPrimary,
                    ),
                  )
                : const Icon(Icons.done_all_rounded, size: 20),
            label: const Text('Tümünü Okundu İşaretle'),
          ),
        ),
      ),
    );
  }
}
