import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_theme.dart';
import 'otp_code_input.dart';

class ForgotPasswordCodeStep extends StatefulWidget {
  final String email;
  final bool isLoading;
  final bool isResending;
  final bool hasServerError;
  final int resendSecondsRemaining;
  final VoidCallback onInputChanged;
  final VoidCallback onChangeEmail;
  final VoidCallback onResend;
  final ValueChanged<String> onSubmit;

  const ForgotPasswordCodeStep({
    super.key,
    required this.email,
    required this.isLoading,
    required this.isResending,
    required this.hasServerError,
    required this.resendSecondsRemaining,
    required this.onInputChanged,
    required this.onChangeEmail,
    required this.onResend,
    required this.onSubmit,
  });

  @override
  State<ForgotPasswordCodeStep> createState() => _ForgotPasswordCodeStepState();
}

class _ForgotPasswordCodeStepState extends State<ForgotPasswordCodeStep> {
  String _code = '';
  String? _localError;

  bool get _isBusy => widget.isLoading || widget.isResending;

  String get _resendLabel {
    if (widget.isResending) return 'Gönderiliyor...';
    if (widget.resendSecondsRemaining > 0) {
      return 'Tekrar gönder (${widget.resendSecondsRemaining} sn)';
    }
    return 'Kodu Tekrar Gönder';
  }

  void _submit() {
    if (_isBusy) return;
    if (_code.length < 6) {
      setState(() {
        _localError = 'Lütfen 6 haneli doğrulama kodunu eksiksiz girin';
      });
      return;
    }
    FocusScope.of(context).unfocus();
    widget.onSubmit(_code);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canResend = widget.resendSecondsRemaining == 0 && !_isBusy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.email,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              style: AppButtonStyles.compactText(context),
              onPressed: _isBusy ? null : widget.onChangeEmail,
              child: const Text('E-postayı değiştir'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        OtpCodeInput(
          enabled: !_isBusy,
          hasError: _localError != null || widget.hasServerError,
          onChanged: (value) {
            _code = value;
            if (_localError != null) {
              setState(() => _localError = null);
            }
            widget.onInputChanged();
          },
        ),
        if (_localError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _localError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        ElevatedButton(
          onPressed: _isBusy ? null : _submit,
          child: widget.isLoading
              ? SizedBox(
                  width: AppSizes.progressIndicatorSm,
                  height: AppSizes.progressIndicatorSm,
                  child: CircularProgressIndicator(
                    strokeWidth: AppSizes.progressStrokeWidth,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              : const Text('Kodu Doğrula'),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: TextButton(
            onPressed: canResend ? widget.onResend : null,
            child: Text(_resendLabel),
          ),
        ),
      ],
    );
  }
}
