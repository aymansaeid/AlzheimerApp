import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class PermissionOverlayHeader extends StatelessWidget {
  final String roleLabel;
  final String stepLabel;
  final bool isLogoutDisabled;
  final VoidCallback onLogout;

  const PermissionOverlayHeader({
    super.key,
    required this.roleLabel,
    required this.stepLabel,
    required this.isLogoutDisabled,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
      child: Row(
        children: [
          _HeaderPill(
            label: roleLabel,
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
            foregroundColor: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          _HeaderPill(
            label: stepLabel,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            foregroundColor: theme.colorScheme.onSurfaceVariant,
          ),
          const Spacer(),
          TextButton(
            onPressed: isLogoutDisabled ? null : onLogout,
            style: AppButtonStyles.subtleText(
              context,
              foregroundColor: theme.colorScheme.onSurfaceVariant,
            ),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  const _HeaderPill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.xl,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: foregroundColor,
        ),
      ),
    );
  }
}
