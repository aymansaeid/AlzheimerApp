import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class MedicineInstructionsCard extends StatelessWidget {
  final String instructions;

  const MedicineInstructionsCard({super.key, required this.instructions});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: AppRadius.xl,
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _headerRow(context),
          const SizedBox(height: 12),
          _instructionsBody(context),
        ],
      ),
    );
  }

  Widget _headerRow(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.info_outline,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Text(
          'Kullanım Talimatı',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _instructionsBody(BuildContext context) {
    return Text(
      instructions,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4),
    );
  }
}
