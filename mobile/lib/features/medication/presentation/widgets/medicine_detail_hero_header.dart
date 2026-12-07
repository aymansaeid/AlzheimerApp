import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class MedicineDetailHeroHeader extends StatelessWidget {
  final String medicineName;
  final bool isMissed;
  final bool isWarningState;

  const MedicineDetailHeroHeader({
    super.key,
    required this.medicineName,
    required this.isMissed,
    required this.isWarningState,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _statusCircleIcon(context),
        const SizedBox(height: 12),
        _titleText(context),
      ],
    );
  }

  Widget _statusCircleIcon(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.appColors;

    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: isMissed
            ? appColors.dangerContainer
            : isWarningState
            ? appColors.warningContainer
            : theme.colorScheme.surface,
        shape: BoxShape.circle,
        border: isMissed
            ? Border.all(color: appColors.dangerBorder, width: 2)
            : isWarningState
            ? Border.all(color: appColors.warningBorder, width: 2)
            : Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: appColors.softShadow,
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(
        isMissed
            ? Icons.warning_amber_rounded
            : isWarningState
            ? Icons.schedule_rounded
            : Icons.medication,
        size: 64,
        color: isMissed
            ? appColors.danger
            : isWarningState
            ? appColors.warning
            : theme.colorScheme.primary,
      ),
    );
  }

  Widget _titleText(BuildContext context) {
    return Text(
      medicineName,
      style: AppTextStyles.detailHeroTitle(context),
      textAlign: TextAlign.center,
    );
  }
}
