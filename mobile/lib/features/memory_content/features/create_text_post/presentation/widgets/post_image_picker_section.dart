import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/widgets/app_cached_image.dart';
import 'package:mobile/core/widgets/image_preview_dialog.dart';

class PostImagePickerSection extends StatelessWidget {
  final File? selectedImage;
  final String? existingImageUrl;
  final VoidCallback onPickImage;
  final VoidCallback onRemoveImage;
  final bool isPickingImage;

  const PostImagePickerSection({
    super.key,
    required this.selectedImage,
    this.existingImageUrl,
    required this.onPickImage,
    required this.onRemoveImage,
    this.isPickingImage = false,
  });

  @override
  Widget build(BuildContext context) {
    final trimmedExistingUrl = existingImageUrl?.trim() ?? '';
    final hasExistingImage =
        selectedImage == null && trimmedExistingUrl.isNotEmpty;

    if (selectedImage != null || hasExistingImage) {
      return Stack(
        alignment: Alignment.topRight,
        children: [
          Semantics(
            button: true,
            label: 'Fotoğrafı büyüt',
            child: GestureDetector(
              onTap: () => ImagePreviewDialog.show(
                context,
                imageSource: selectedImage != null
                    ? selectedImage!.path
                    : trimmedExistingUrl,
                isLocalFile: selectedImage != null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: SizedBox(
                    width: double.infinity,
                    child: selectedImage != null
                        ? Image.file(selectedImage!, fit: BoxFit.cover)
                        : AppCachedImage(
                            imageUrl: trimmedExistingUrl,
                            fit: BoxFit.cover,
                          ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: CircleAvatar(
              backgroundColor: Theme.of(context).appColors.overlaySurface,
              radius: 16,
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.close,
                  color: Theme.of(context).appColors.onOverlay,
                  size: 18,
                ),
                onPressed: onRemoveImage,
              ),
            ),
          ),
        ],
      );
    }

    return InkWell(
      onTap: isPickingImage ? null : onPickImage,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: 120,
        decoration: BoxDecoration(
          color: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
            style: BorderStyle.solid,
            width: 1.2,
          ),
        ),
        child: isPickingImage
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Görsel seçiliyor...',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 36,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Fotoğraf Ekle (Opsiyonel)',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
