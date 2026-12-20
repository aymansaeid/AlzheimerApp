import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class RelationshipBadge extends StatelessWidget {
  final String? relationshipType;
  final bool canEdit;
  final bool isUpdating;
  final VoidCallback? onTap;

  const RelationshipBadge({
    super.key,
    required this.relationshipType,
    this.canEdit = false,
    this.isUpdating = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final trimmed = relationshipType?.trim() ?? '';
    final hasRelationship = trimmed.isNotEmpty;

    if (!canEdit && !hasRelationship) {
      return const SizedBox.shrink();
    }

    final labelStyle = AppTextStyles.badgeLabel(
      context,
      color: colorScheme.onSecondaryContainer,
    );

    if (!canEdit) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colorScheme.secondaryContainer,
          borderRadius: AppRadius.full,
        ),
        child: Text(trimmed, style: labelStyle),
      );
    }

    return Semantics(
      button: true,
      label: 'Yakınlık bilgisini düzenle',
      child: Material(
        color: colorScheme.secondaryContainer,
        borderRadius: AppRadius.full,
        child: InkWell(
          borderRadius: AppRadius.full,
          onTap: isUpdating ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hasRelationship ? trimmed : 'Yakınlık ekle',
                  style: labelStyle,
                ),
                const SizedBox(width: AppSpacing.xs),
                if (isUpdating)
                  SizedBox(
                    width: AppSizes.iconXs,
                    height: AppSizes.iconXs,
                    child: CircularProgressIndicator(
                      strokeWidth: AppSizes.progressStrokeWidth,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  )
                else
                  Icon(
                    Icons.edit_outlined,
                    size: AppSizes.iconXs,
                    color: colorScheme.onSecondaryContainer,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
