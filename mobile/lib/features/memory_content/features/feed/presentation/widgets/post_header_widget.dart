import 'package:material_ui/material_ui.dart';

import '../../../../../../core/widgets/avatar_circle.dart';

class PostHeaderWidget extends StatelessWidget {
  final String userName;
  final String? userProfilePhotoUrl;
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
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onDelete?.call();
            },
            child: const Text(
              'Sil',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                    size: 44,
                    imageUrl: userProfilePhotoUrl,
                    backgroundColor: Colors.grey.shade300,
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          _formatTime(createdAt),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 11,
                          ),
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
                      color: Colors.white,
                      elevation: 4,
                      shadowColor: Colors.black.withValues(alpha: 0.15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.shade200),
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
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 22,
                                        color: Colors.black87,
                                      ),
                                      SizedBox(width: 12),
                                      Text(
                                        'Düzenle',
                                        style: TextStyle(
                                          color: Colors.black87,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            if (widget.canUpdate && widget.canDelete)
                              Divider(
                                height: 1,
                                thickness: 0.6,
                                color: Colors.grey.shade200,
                              ),
                            if (widget.canDelete)
                              InkWell(
                                onTap: () {
                                  _controller.hide();
                                  widget.onDelete();
                                },
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.delete_outline,
                                        size: 22,
                                        color: Colors.red,
                                      ),
                                      SizedBox(width: 12),
                                      Text(
                                        'Sil',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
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
