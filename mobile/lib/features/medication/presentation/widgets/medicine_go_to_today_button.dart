import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class MedicineGoToTodayButton extends StatelessWidget {
  final bool visible;
  final VoidCallback onPressed;

  const MedicineGoToTodayButton({
    super.key,
    required this.visible,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: visible
          ? Padding(
              key: const ValueKey('go_to_today_button'),
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: onPressed,
                icon: const Icon(Icons.today, size: 18),
                label: const Text('Bugüne Git'),
                style: AppButtonStyles.pillTintedText(context),
              ),
            )
          : const SizedBox.shrink(key: ValueKey('empty_today_slot')),
    );
  }
}
