import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';

class ProfileInfoCard extends StatelessWidget {
  final User user;
  final ThemeMode? themeMode;
  final VoidCallback? onThemeTap;

  const ProfileInfoCard({
    super.key,
    required this.user,
    this.themeMode,
    this.onThemeTap,
  });

  String _themeLabel(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'Açık Tema',
      ThemeMode.dark => 'Koyu Tema',
      ThemeMode.system => 'Sistem Varsayılanı',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formattedDate = DateFormat('dd.MM.yyyy').format(user.createdAt);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: AppCardStyles.surfaceShape(context),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            children: [
              _ProfileInfoTile(
                icon: Icons.person_outline_rounded,
                title: 'Kullanıcı Rolü',
                subtitle: user.role == 'patient'
                    ? 'Hasta Hesabı'
                    : 'Takipçi Hesabı',
              ),
              const Divider(height: 1, indent: 56),
              _ProfileInfoTile(
                icon: Icons.calendar_today_rounded,
                title: 'Kayıt Tarihi',
                subtitle: formattedDate,
              ),
              if (user.phone != null && user.phone!.isNotEmpty) ...[
                const Divider(height: 1, indent: 56),
                _ProfileInfoTile(
                  icon: Icons.phone_android_rounded,
                  title: 'Telefon Numarası',
                  subtitle: user.phone!,
                ),
              ],
              const Divider(height: 1, indent: 56),
              _ProfileInfoTile(
                icon: Icons.check_circle_outline_rounded,
                title: 'Hesap Durumu',
                subtitle: 'Aktif',
                subtitleColor: theme.colorScheme.primary,
              ),
              if (themeMode != null && onThemeTap != null) ...[
                const Divider(height: 1, indent: 56),
                _ProfileInfoTile(
                  icon: switch (themeMode!) {
                    ThemeMode.light => Icons.light_mode_rounded,
                    ThemeMode.dark => Icons.dark_mode_rounded,
                    ThemeMode.system => Icons.brightness_auto_rounded,
                  },
                  title: 'Görünüm',
                  subtitle: _themeLabel(themeMode!),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  onTap: onThemeTap,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileInfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _ProfileInfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.subtitleColor,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: AppRadius.md,
        ),
        child: Icon(icon, color: colorScheme.primary, size: 24),
      ),
      title: Text(
        title,
        style: AppTextStyles.metaCaption(context),
      ),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.cardTitle(
          context,
          color: subtitleColor ?? colorScheme.onSurface,
        ),
      ),
      trailing: trailing,
    );
  }
}
