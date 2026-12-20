import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_theme.dart';

class ForgotPasswordEmailStep extends StatefulWidget {
  final String initialEmail;
  final bool isLoading;
  final VoidCallback onInputChanged;
  final ValueChanged<String> onSubmit;

  const ForgotPasswordEmailStep({
    super.key,
    required this.initialEmail,
    required this.isLoading,
    required this.onInputChanged,
    required this.onSubmit,
  });

  @override
  State<ForgotPasswordEmailStep> createState() =>
      _ForgotPasswordEmailStepState();
}

class _ForgotPasswordEmailStepState extends State<ForgotPasswordEmailStep> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  static final RegExp _emailRegex =
      RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isLoading) return;
    if (_formKey.currentState?.validate() ?? false) {
      FocusScope.of(context).unfocus();
      widget.onSubmit(_emailController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _emailController,
            enabled: !widget.isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            style: theme.textTheme.bodyLarge,
            onChanged: (_) => widget.onInputChanged(),
            onFieldSubmitted: (_) => _submit(),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Bu alan boş bırakılamaz';
              }
              if (!_emailRegex.hasMatch(trimmed)) {
                return 'Geçerli bir e-posta adresi giriniz';
              }
              return null;
            },
            decoration: const InputDecoration(
              labelText: 'E-posta',
              prefixIcon: Icon(Icons.email_outlined, size: AppSizes.iconMd),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          ElevatedButton(
            onPressed: widget.isLoading ? null : _submit,
            child: widget.isLoading
                ? SizedBox(
                    width: AppSizes.progressIndicatorSm,
                    height: AppSizes.progressIndicatorSm,
                    child: CircularProgressIndicator(
                      strokeWidth: AppSizes.progressStrokeWidth,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                : const Text('Doğrulama Kodu Gönder'),
          ),
        ],
      ),
    );
  }
}
