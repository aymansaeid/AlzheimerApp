import 'package:material_ui/material_ui.dart';

class CreatePostSubmitAction extends StatelessWidget {
  final bool isSubmitting;
  final bool canSubmit;
  final bool isEditMode;
  final VoidCallback onSubmit;

  const CreatePostSubmitAction({
    super.key,
    required this.isSubmitting,
    required this.canSubmit,
    required this.isEditMode,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: isSubmitting ? _loadingIndicator() : _submitButton(context),
    );
  }

  Widget _loadingIndicator() {
    return const Center(
      child: SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  Widget _submitButton(BuildContext context) {
    final theme = Theme.of(context);

    return TextButton(
      onPressed: canSubmit ? onSubmit : null,
      child: Text(
        isEditMode ? 'Kaydet' : 'Paylaş',
        style: theme.textTheme.labelLarge?.copyWith(
          color: canSubmit
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
