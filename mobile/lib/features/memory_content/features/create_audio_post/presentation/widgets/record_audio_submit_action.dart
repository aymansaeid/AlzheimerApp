import 'package:material_ui/material_ui.dart';

class RecordAudioSubmitAction extends StatelessWidget {
  final bool isSubmitting;
  final bool canSubmit;
  final VoidCallback onSubmit;

  const RecordAudioSubmitAction({
    super.key,
    required this.isSubmitting,
    required this.canSubmit,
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
    return TextButton(
      onPressed: canSubmit ? onSubmit : null,
      child: Text(
        'Gönder',
        style: Theme.of(context).textTheme.labelLarge,
      ),
    );
  }
}
