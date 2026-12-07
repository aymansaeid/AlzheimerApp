import 'package:material_ui/material_ui.dart';

import '../../../../../../core/theme/app_theme.dart';
import '../../../../../../core/widgets/avatar_circle.dart';

class PostHeaderWidget extends StatelessWidget {
  final String userName;
  final String? userProfilePhotoUrl;
  final String? relationship;
  final DateTime createdAt;
  final bool canDelete;
  final bool canUpdate;
  final VoidCallback? onDelete;
  final VoidCallback? onUpdate;
  final VoidCallback? onProfileTap;

  const PostHeaderWidget({
    super.key,
    required this.userName,
    this.userProfilePhotoUrl,
    this.relationship,
    required this.createdAt,
    this.canDelete = false,
    this.canUpdate = false,
    this.onDelete,
    this.onUpdate,
    this.onProfileTap,
  });

  String _formatTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Az önce';
    if (diff.inMinutes < 60) return '${diff.inMinutes} dk';
    if (diff.inHours < 24) return '${diff.inHours} sa';
    return '${diff.inDays} g';
  }

  void _showDeleteConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Anıyı Sil'),
        content: const Text(
          'Bu anıyı silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('İptal'),
          ),
          TextButton(
            style: AppButtonStyles.destructiveText(context),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onDelete?.call();
            },
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trimmedRelationship = relationship?.trim() ?? '';
    final showRelationship =
        trimmedRelationship.isNotEmpty &&
        trimmedRelationship.toLowerCase() != userName.trim().toLowerCase();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onProfileTap,
              child: Row(
                children: [
                  AvatarCircle(
                    initials: userName.isNotEmpty
                        ? userName[0].toUpperCase()
                        : '?',
                    size: AppSizes.avatarMd,
                    imageUrl: userProfilePhotoUrl,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    textStyle: AppTextStyles.cardTitle(context),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            if (showRelationship) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer
                                      .withValues(alpha: 0.65),
                                  borderRadius: AppRadius.full,
                                ),
                                child: Text(
                                  trimmedRelationship,
                                  style: AppTextStyles.badgeLabel(
                                    context,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatTime(createdAt),
                          style: AppTextStyles.metaCaption(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (canDelete || canUpdate)
            _PostActionMenu(
              canDelete: canDelete,
              canUpdate: canUpdate,
              onUpdate: onUpdate,
              onDelete: () => _showDeleteConfirmDialog(context),
            ),
        ],
      ),
    );
  }
}

class _PostActionMenu extends StatefulWidget {
  final bool canDelete;
  final bool canUpdate;
  final VoidCallback? onUpdate;
  final VoidCallback onDelete;

  const _PostActionMenu({
    required this.canDelete,
    required this.canUpdate,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<_PostActionMenu> createState() => _PostActionMenuState();
}

class _PostActionMenuState extends State<_PostActionMenu> {
  final OverlayPortalController _controller = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  late final Object _tapGroupId = Object();

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: TapRegion(
        groupId: _tapGroupId,
        child: OverlayPortal(
          controller: _controller,
          overlayChildBuilder: (context) {
            return Positioned.fill(
              child: Align(
                alignment: Alignment.topLeft,
                child: CompositedTransformFollower(
                  link: _layerLink,
                  showWhenUnlinked: false,
                  targetAnchor: Alignment.bottomRight,
                  followerAnchor: Alignment.topRight,
                  offset: const Offset(0, 0),
                  child: TapRegion(
                    groupId: _tapGroupId,
                    onTapOutside: (_) => _controller.hide(),
                    child: Material(
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      elevation: 4,
                      shadowColor: Theme.of(context).appColors.softShadow,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.md,
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: IntrinsicWidth(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.canUpdate)
                              InkWell(
                                onTap: () {
                                  _controller.hide();
                                  widget.onUpdate?.call();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 22,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Düzenle',
                                        style: AppTextStyles.menuItem(context),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            if (widget.canUpdate && widget.canDelete)
                              Divider(
                                height: 1,
                                thickness: 0.6,
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                            if (widget.canDelete)
                              InkWell(
                                onTap: () {
                                  _controller.hide();
                                  widget.onDelete();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.delete_outline,
                                        size: 22,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.error,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Sil',
                                        style: AppTextStyles.menuItem(
                                          context,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.error,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: IconButton(
            icon: const Icon(Icons.more_horiz, size: 20),
            onPressed: _controller.toggle,
          ),
        ),
      ),
    );
  }
}
