import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../cubit/forgot_password_state.dart';

class ForgotPasswordHeader extends StatelessWidget {
  final ForgotPasswordStep step;
  final bool isBusy;
  final VoidCallback onClose;

  const ForgotPasswordHeader({
    super.key,
    required this.step,
    required this.isBusy,
    required this.onClose,
  });

  String get _title => switch (step) {
        ForgotPasswordStep.email => 'Şifremi Unuttum',
        ForgotPasswordStep.code => 'Doğrulama Kodu',
        ForgotPasswordStep.newPassword => 'Yeni Şifre Belirle',
      };

  String get _subtitle => switch (step) {
        ForgotPasswordStep.email =>
          'Kayıtlı e-posta adresinizi girin, size 6 haneli bir doğrulama kodu gönderelim.',
        ForgotPasswordStep.code =>
          'E-postanıza gelen 6 haneli kodu girin. Kod 15 dakika geçerlidir.',
        ForgotPasswordStep.newPassword =>
          'Hesabınız için en az 6 karakterli yeni bir şifre oluşturun.',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeIndex = step.index;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _title,
                style: theme.textTheme.headlineMedium,
              ),
            ),
            IconButton(
              onPressed: isBusy ? null : onClose,
              icon: const Icon(
                Icons.close_rounded,
                size: AppSizes.iconMd,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _subtitle,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: List.generate(
            ForgotPasswordStep.values.length,
            (index) => Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == ForgotPasswordStep.values.length - 1
                      ? 0
                      : AppSpacing.sm,
                ),
                child: AnimatedContainer(
                  duration: AppDurations.short,
                  height: AppSizes.stepIndicatorHeight,
                  decoration: BoxDecoration(
                    color: index <= activeIndex
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: AppRadius.full,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
