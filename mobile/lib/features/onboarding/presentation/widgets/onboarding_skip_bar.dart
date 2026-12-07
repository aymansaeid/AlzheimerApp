import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class OnboardingSkipBar extends StatelessWidget {
  final bool visible;
  final bool isDisabled;
  final VoidCallback onSkip;

  const OnboardingSkipBar({
    super.key,
    required this.visible,
    required this.isDisabled,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (visible)
              TextButton(
                onPressed: isDisabled ? null : onSkip,
                style: AppButtonStyles.subtleText(
                  context,
                  foregroundColor: colorScheme.onSurfaceVariant,
                ),
                child: const Text('Atla'),
              ),
          ],
        ),
      ),
    );
  }
}
