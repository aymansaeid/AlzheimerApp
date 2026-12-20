import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_theme.dart';

class ForgotPasswordNewPasswordStep extends StatefulWidget {
  final bool isLoading;
  final VoidCallback onInputChanged;
  final ValueChanged<String> onSubmit;

  const ForgotPasswordNewPasswordStep({
    super.key,
    required this.isLoading,
    required this.onInputChanged,
    required this.onSubmit,
  });

  @override
  State<ForgotPasswordNewPasswordStep> createState() =>
      _ForgotPasswordNewPasswordStepState();
}

class _ForgotPasswordNewPasswordStepState
    extends State<ForgotPasswordNewPasswordStep> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isLoading) return;
    if (_formKey.currentState?.validate() ?? false) {
      FocusScope.of(context).unfocus();
      widget.onSubmit(_passwordController.text);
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
            controller: _passwordController,
            enabled: !widget.isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            style: theme.textTheme.bodyLarge,
            onChanged: (_) => widget.onInputChanged(),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Şifre alanı boş bırakılamaz';
              }
              if (value.length < 6) {
                return 'Şifre en az 6 karakter olmalıdır';
              }
              return null;
            },
            decoration: InputDecoration(
              labelText: 'Yeni Şifre',
              prefixIcon: const Icon(
                Icons.lock_outline,
                size: AppSizes.iconMd,
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: AppSizes.iconMd,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _confirmController,
            enabled: !widget.isLoading,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            style: theme.textTheme.bodyLarge,
            onChanged: (_) => widget.onInputChanged(),
            onFieldSubmitted: (_) => _submit(),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Şifre tekrarı boş bırakılamaz';
              }
              if (value != _passwordController.text) {
                return 'Şifreler eşleşmiyor';
              }
              return null;
            },
            decoration: InputDecoration(
              labelText: 'Yeni Şifre (Tekrar)',
              prefixIcon: const Icon(
                Icons.lock_outline,
                size: AppSizes.iconMd,
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscureConfirm = !_obscureConfirm);
                },
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: AppSizes.iconMd,
                ),
              ),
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
                : const Text('Şifreyi Güncelle'),
          ),
        ],
      ),
    );
  }
}
