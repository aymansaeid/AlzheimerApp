import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class PatientSwitchingIndicator extends StatelessWidget {
  const PatientSwitchingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: AppRadius.xs,
          child: const LinearProgressIndicator(minHeight: 3),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}
