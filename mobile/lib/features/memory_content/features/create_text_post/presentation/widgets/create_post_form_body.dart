import 'package:material_ui/material_ui.dart';

import '../cubit/create_post_state.dart';
import 'post_image_picker_section.dart';

class CreatePostFormBody extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController contentController;
  final CreatePostState state;
  final bool isSubmitting;
  final ValueChanged<String> onTitleChanged;
  final ValueChanged<String> onContentChanged;
  final VoidCallback onPickImage;
  final VoidCallback onRemoveImage;

  const CreatePostFormBody({
    super.key,
    required this.titleController,
    required this.contentController,
    required this.state,
    required this.isSubmitting,
    required this.onTitleChanged,
    required this.onContentChanged,
    required this.onPickImage,
    required this.onRemoveImage,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitleField(context),
          const Divider(),
          const SizedBox(height: 16),
          _buildContentField(),
          const SizedBox(height: 16),
          _buildImagePicker(),
        ],
      ),
    );
  }

  Widget _buildTitleField(BuildContext context) {
    final theme = Theme.of(context);

    return TextField(
      controller: titleController,
      enabled: !isSubmitting,
      onChanged: onTitleChanged,
      decoration: InputDecoration(
        hintText: 'Başlık (Opsiyonel)',
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        hintStyle: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
        ),
      ),
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildContentField() {
    return TextField(
      controller: contentController,
      enabled: !isSubmitting,
      maxLines: null,
      minLines: 4,
      onChanged: onContentChanged,
      decoration: const InputDecoration(
        hintText: 'Neler düşünüyorsun?',
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      ),
    );
  }

  Widget _buildImagePicker() {
    return PostImagePickerSection(
      selectedImage: state.selectedImage,
      existingImageUrl: state.existingImageUrl,
      isPickingImage: state.isPickingImage,
      onPickImage: isSubmitting ? () {} : onPickImage,
      onRemoveImage: isSubmitting ? () {} : onRemoveImage,
    );
  }
}
