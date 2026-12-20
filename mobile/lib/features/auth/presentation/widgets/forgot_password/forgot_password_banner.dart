import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_theme.dart';

enum ForgotPasswordBannerType { info, error }

class ForgotPasswordBanner extends StatelessWidget {
  final String message;
  final ForgotPasswordBannerType type;

  const ForgotPasswordBanner({
    super.key,
    required this.message,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;

    final isError = type == ForgotPasswordBannerType.error;
    final backgroundColor =
        isError ? colorScheme.errorContainer : appColors.infoContainer;
    final borderColor = isError ? colorScheme.error : appColors.infoBorder;
    final foregroundColor =
        isError ? colorScheme.onErrorContainer : appColors.onInfoContainer;
    final icon =
        isError ? Icons.error_outline_rounded : Icons.info_outline_rounded;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.md,
        border: Border.all(
          color: borderColor,
          width: AppSizes.borderWidthThin,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foregroundColor, size: AppSizes.iconSm),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
