import 'package:equatable/equatable.dart';

enum ForgotPasswordStep { email, code, newPassword }

class ForgotPasswordState extends Equatable {
  final ForgotPasswordStep step;
  final String email;
  final String code;
  final bool isLoading;
  final bool isResending;
  final int resendSecondsRemaining;
  final String? errorMessage;
  final String? infoMessage;
  final bool isCompleted;

  const ForgotPasswordState({
    this.step = ForgotPasswordStep.email,
    this.email = '',
    this.code = '',
    this.isLoading = false,
    this.isResending = false,
    this.resendSecondsRemaining = 0,
    this.errorMessage,
    this.infoMessage,
    this.isCompleted = false,
  });

  bool get isBusy => isLoading || isResending;
  bool get canResend => resendSecondsRemaining == 0 && !isBusy;

  ForgotPasswordState copyWith({
    ForgotPasswordStep? step,
    String? email,
    String? code,
    bool? isLoading,
    bool? isResending,
    int? resendSecondsRemaining,
    String? errorMessage,
    String? infoMessage,
    bool? isCompleted,
    bool clearError = false,
    bool clearInfo = false,
  }) {
    return ForgotPasswordState(
      step: step ?? this.step,
      email: email ?? this.email,
      code: code ?? this.code,
      isLoading: isLoading ?? this.isLoading,
      isResending: isResending ?? this.isResending,
      resendSecondsRemaining:
          resendSecondsRemaining ?? this.resendSecondsRemaining,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  @override
  List<Object?> get props => [
        step,
        email,
        code,
        isLoading,
        isResending,
        resendSecondsRemaining,
        errorMessage,
        infoMessage,
        isCompleted,
      ];
}
