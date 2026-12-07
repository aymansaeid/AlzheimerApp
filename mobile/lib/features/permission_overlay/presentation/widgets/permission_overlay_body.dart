import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/permission_guard_snapshot.dart';
import '../models/permission_overlay_content.dart';
import 'permission_bullet_card.dart';

class PermissionOverlayBody extends StatelessWidget {
  final RequiredPermissionType blockingPermission;
  final PermissionOverlayContent content;

  const PermissionOverlayBody({
    super.key,
    required this.blockingPermission,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: Column(
          key: ValueKey(blockingPermission),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: content.accentColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: content.accentColor.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Icon(
                  content.icon,
                  size: 42,
                  color: content.accentColor,
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              content.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              content.description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            if (content.settingsPathCallout != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: AppRadius.lg,
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.settings_suggest_rounded,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        content.settingsPathCallout!,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            ...content.bullets.map(
              (bullet) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PermissionBulletCard(
                  icon: bullet.icon,
                  title: bullet.title,
                  subtitle: bullet.subtitle,
                  accentColor: content.accentColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
