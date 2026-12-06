import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/widgets/app_cached_image.dart';
import 'package:mobile/core/widgets/image_preview_dialog.dart';

import '../../domain/entities/memory_content.dart';
import 'post_header_widget.dart';

class TextPostCard extends StatelessWidget {
  final MemoryContent memory;
  final bool canDelete;
  final bool canUpdate;
  final VoidCallback? onDelete;
  final VoidCallback? onUpdate;
  final VoidCallback? onAuthorTap;

  const TextPostCard({
    super.key,
    required this.memory,
    this.canDelete = false,
    this.canUpdate = false,
    this.onDelete,
    this.onUpdate,
    this.onAuthorTap,
  });

  bool _isLocalFile(String path) =>
      !path.startsWith('http://') && !path.startsWith('https://');

  Widget _buildImagePlaceholder(BuildContext context) {
    final appColors = Theme.of(context).appColors;
    return Container(
      height: 220,
      width: double.infinity,
      color: appColors.mediaPlaceholder,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        size: 40,
        color: appColors.mediaPlaceholderIcon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmedFileUrl = memory.fileUrl.trim();
    final hasImage =
        trimmedFileUrl.isNotEmpty &&
        (memory.contentType == MemoryContentType.photo ||
            memory.contentType == MemoryContentType.identityCard);
    final hasTitle = memory.title != null && memory.title!.trim().isNotEmpty;
    final hasContent =
        memory.description != null && memory.description!.trim().isNotEmpty;
    final createdAt = DateTime.tryParse(memory.createdAt) ?? DateTime.now();
    final displayName =
        (memory.uploaderName != null && memory.uploaderName!.isNotEmpty)
        ? memory.uploaderName!
        : (memory.relationship.isNotEmpty ? memory.relationship : 'Yakını');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 0.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PostHeaderWidget(
            userName: displayName,
            userProfilePhotoUrl: memory.uploaderProfilePhotoUrl,
            createdAt: createdAt,
            canDelete: canDelete,
            canUpdate: canUpdate,
            onDelete: onDelete,
            onUpdate: onUpdate,
            onProfileTap: onAuthorTap,
          ),
          if (hasImage) ...[
            Semantics(
              button: true,
              label: 'Fotoğrafı büyüt',
              child: GestureDetector(
                onTap: () => ImagePreviewDialog.show(
                  context,
                  imageSource: trimmedFileUrl,
                  isLocalFile: _isLocalFile(trimmedFileUrl),
                  caption: hasTitle ? memory.title : null,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 350),
                  child: SizedBox(
                    width: double.infinity,
                    child: _isLocalFile(trimmedFileUrl)
                        ? Image.file(
                            File(trimmedFileUrl),
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.medium,
                          )
                        : AppCachedImage(
                            imageUrl: trimmedFileUrl,
                            fit: BoxFit.cover,
                            cacheWidthHint: MediaQuery.sizeOf(context).width,
                            placeholderBuilder: _buildImagePlaceholder,
                            errorBuilder: (ctx) {
                              final appColors = Theme.of(ctx).appColors;
                              return Container(
                                height: 220,
                                width: double.infinity,
                                color: appColors.mediaPlaceholder,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.broken_image,
                                  size: 40,
                                  color: appColors.mediaPlaceholderIcon,
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ),
            ),
          ],
          if (hasTitle || hasContent)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasTitle) ...[
                    Text(
                      memory.title!,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: hasImage ? 15 : 18,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  if (hasContent)
                    Text(
                      memory.description!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.3,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
