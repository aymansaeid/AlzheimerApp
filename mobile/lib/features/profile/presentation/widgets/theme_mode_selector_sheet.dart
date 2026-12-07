import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/theme_cubit.dart';

Future<void> showThemeModeSelectorSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: context.read<ThemeCubit>(),
      child: const ThemeModeSelectorSheet(),
    ),
  );
}

class ThemeModeSelectorSheet extends StatelessWidget {
  const ThemeModeSelectorSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, currentMode) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Görünüm Teması',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Uygulamanın görünümünü seçin. Seçiminiz cihazda kaydedilir.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                _ThemeOptionTile(
                  icon: Icons.brightness_auto_rounded,
                  title: 'Sistem',
                  subtitle: 'Telefonun anlık temasını takip eder',
                  isSelected: currentMode == ThemeMode.system,
                  onTap: () => _selectMode(context, ThemeMode.system),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ThemeOptionTile(
                  icon: Icons.light_mode_rounded,
                  title: 'Açık',
                  subtitle: 'Her zaman açık tema kullanılır',
                  isSelected: currentMode == ThemeMode.light,
                  onTap: () => _selectMode(context, ThemeMode.light),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ThemeOptionTile(
                  icon: Icons.dark_mode_rounded,
                  title: 'Koyu',
                  subtitle: 'Her zaman koyu tema kullanılır',
                  isSelected: currentMode == ThemeMode.dark,
                  onTap: () => _selectMode(context, ThemeMode.dark),
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: AppButtonStyles.subtleText(
                      context,
                      foregroundColor: colorScheme.onSurfaceVariant,
                    ),
                    child: const Text('Kapat'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _selectMode(BuildContext context, ThemeMode mode) {
    context.read<ThemeCubit>().setThemeMode(mode);
    Navigator.of(context).pop();
  }
}

class _ThemeOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: isSelected
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lg,
        side: BorderSide(
          color: isSelected ? colorScheme.primary : colorScheme.outlineVariant,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primary.withValues(alpha: 0.16)
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: AppRadius.md,
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: isSelected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isSelected
                            ? colorScheme.onPrimaryContainer.withValues(
                                alpha: 0.85,
                              )
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  color: colorScheme.primary,
                  size: 24,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
