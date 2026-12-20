import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../cubit/forgot_password_cubit.dart';
import '../../cubit/forgot_password_state.dart';
import 'forgot_password_banner.dart';
import 'forgot_password_code_step.dart';
import 'forgot_password_email_step.dart';
import 'forgot_password_header.dart';
import 'forgot_password_new_password_step.dart';

Future<String?> showForgotPasswordBottomSheet(
  BuildContext context, {
  String? initialEmail,
  ForgotPasswordCubit? cubit,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final child = ForgotPasswordBottomSheet(
        initialEmail: initialEmail ?? '',
      );
      if (cubit != null) {
        return BlocProvider.value(value: cubit, child: child);
      }
      return BlocProvider(
        create: (_) => getIt<ForgotPasswordCubit>(),
        child: child,
      );
    },
  );
}

class ForgotPasswordBottomSheet extends StatelessWidget {
  final String initialEmail;

  const ForgotPasswordBottomSheet({
    super.key,
    this.initialEmail = '',
  });

  @override
  Widget build(BuildContext context) {
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    return BlocConsumer<ForgotPasswordCubit, ForgotPasswordState>(
      listenWhen: (previous, current) =>
          !previous.isCompleted && current.isCompleted,
      listener: (context, state) {
        Navigator.of(context).pop(state.email);
      },
      builder: (context, state) {
        final cubit = context.read<ForgotPasswordCubit>();
        final bannerMessage = state.errorMessage ?? state.infoMessage;
        final bannerType = state.errorMessage != null
            ? ForgotPasswordBannerType.error
            : ForgotPasswordBannerType.info;

        return PopScope(
          canPop: !state.isBusy,
          child: AbsorbPointer(
            absorbing: state.isBusy,
            child: Padding(
              padding: EdgeInsets.only(bottom: viewInsetsBottom),
              child: SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSizes.sheetMaxWidth,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xxl,
                        0,
                        AppSpacing.xxl,
                        AppSpacing.xxl,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ForgotPasswordHeader(
                            step: state.step,
                            isBusy: state.isBusy,
                            onClose: () => Navigator.of(context).pop(),
                          ),
                          if (bannerMessage != null) ...[
                            const SizedBox(height: AppSpacing.lg),
                            ForgotPasswordBanner(
                              message: bannerMessage,
                              type: bannerType,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xl),
                          AnimatedSwitcher(
                            duration: AppDurations.medium,
                            child: switch (state.step) {
                              ForgotPasswordStep.email =>
                                ForgotPasswordEmailStep(
                                  key: const ValueKey('forgot_email_step'),
                                  initialEmail: state.email.isNotEmpty
                                      ? state.email
                                      : initialEmail,
                                  isLoading: state.isLoading,
                                  onInputChanged: cubit.clearError,
                                  onSubmit: cubit.sendResetCode,
                                ),
                              ForgotPasswordStep.code => ForgotPasswordCodeStep(
                                  key: const ValueKey('forgot_code_step'),
                                  email: state.email,
                                  isLoading: state.isLoading,
                                  isResending: state.isResending,
                                  hasServerError: state.errorMessage != null,
                                  resendSecondsRemaining:
                                      state.resendSecondsRemaining,
                                  onInputChanged: cubit.clearError,
                                  onChangeEmail: cubit.goBackToEmailStep,
                                  onResend: cubit.resendCode,
                                  onSubmit: cubit.verifyCode,
                                ),
                              ForgotPasswordStep.newPassword =>
                                ForgotPasswordNewPasswordStep(
                                  key: const ValueKey('forgot_password_step'),
                                  isLoading: state.isLoading,
                                  onInputChanged: cubit.clearError,
                                  onSubmit: cubit.submitNewPassword,
                                ),
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
