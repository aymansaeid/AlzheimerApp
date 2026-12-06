import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  final BorderSide? borderSide;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.color,
    this.borderSide,
    this.padding,
    this.borderRadius,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: color,
      shape: (borderRadius != null || borderSide != null)
          ? RoundedRectangleBorder(
              borderRadius: borderRadius ?? AppRadius.lg,
              side:
                  borderSide ??
                  BorderSide(color: theme.colorScheme.outlineVariant, width: 1),
            )
          : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
          child: child,
        ),
      ),
    );
  }
}
