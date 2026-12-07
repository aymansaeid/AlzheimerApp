import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class PermissionOverlayFooter extends StatelessWidget {
  final String primaryButtonLabel;
  final bool isChecking;
  final bool isRequesting;
  final VoidCallback onPrimaryAction;
  final VoidCallback onRecheck;

  const PermissionOverlayFooter({
    super.key,
    required this.primaryButtonLabel,
    required this.isChecking,
    required this.isRequesting,
    required this.onPrimaryAction,
    required this.onRecheck,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: isRequesting ? null : onPrimaryAction,
            child: isRequesting
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: theme.colorScheme.onPrimary,
                    ),
                  )
                : Text(primaryButtonLabel),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: (isChecking || isRequesting) ? null : onRecheck,
            style: AppButtonStyles.compactOutlined(
              context,
              foregroundColor: theme.colorScheme.onSurface,
              borderColor: theme.colorScheme.outlineVariant,
              minimumSize: const Size(64, 52),
              borderRadius: AppRadius.lg,
            ),
            child: isChecking
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text('Kontrol Ediliyor...'),
                    ],
                  )
                : const Text('İzni Verdim, Tekrar Kontrol Et'),
          ),
          const SizedBox(height: 12),
          Text(
            'Gerekli izinler verildiğinde kaldığınız yerden devam edeceksiniz.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
