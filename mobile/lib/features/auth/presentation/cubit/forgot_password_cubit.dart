import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/reset_password_usecase.dart';
import '../../domain/usecases/verify_reset_code_usecase.dart';
import 'forgot_password_state.dart';

@injectable
class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  final ForgotPasswordUseCase _forgotPasswordUseCase;
  final VerifyResetCodeUseCase _verifyResetCodeUseCase;
  final ResetPasswordUseCase _resetPasswordUseCase;

  Timer? _resendTimer;

  @visibleForTesting
  Duration resendTickDuration = const Duration(seconds: 1);

  @visibleForTesting
  int resendCooldownSeconds = 60;

  ForgotPasswordCubit(
    this._forgotPasswordUseCase,
    this._verifyResetCodeUseCase,
    this._resetPasswordUseCase,
  ) : super(const ForgotPasswordState());

  Future<void> sendResetCode(String email) async {
    final trimmed = email.trim();
    if (state.isBusy) return;

    emit(state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    final result = await _forgotPasswordUseCase(trimmed);
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(isLoading: false, errorMessage: failure.message),
      ),
      (_) {
        emit(
          state.copyWith(
            step: ForgotPasswordStep.code,
            email: trimmed,
            code: '',
            isLoading: false,
            resendSecondsRemaining: resendCooldownSeconds,
            infoMessage:
                'E-postanıza kod gönderdik. Spam/gereksiz klasörünü de kontrol edin.',
          ),
        );
        _startResendTimer();
      },
    );
  }

  Future<void> resendCode() async {
    if (!state.canResend || state.email.isEmpty) return;

    emit(state.copyWith(isResending: true, clearError: true));
    final result = await _forgotPasswordUseCase(state.email);
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(isResending: false, errorMessage: failure.message),
      ),
      (_) {
        emit(
          state.copyWith(
            isResending: false,
            resendSecondsRemaining: resendCooldownSeconds,
            infoMessage:
                'Yeni doğrulama kodu e-postanıza gönderildi. Spam klasörünü de kontrol edin.',
          ),
        );
        _startResendTimer();
      },
    );
  }

  Future<void> verifyCode(String code) async {
    final trimmed = code.trim();
    if (state.isBusy) return;

    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _verifyResetCodeUseCase(
      email: state.email,
      code: trimmed,
    );
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(isLoading: false, errorMessage: failure.message),
      ),
      (isValid) {
        if (isValid) {
          _cancelResendTimer();
          emit(
            state.copyWith(
              step: ForgotPasswordStep.newPassword,
              code: trimmed,
              isLoading: false,
              resendSecondsRemaining: 0,
              clearInfo: true,
            ),
          );
        } else {
          emit(
            state.copyWith(
              isLoading: false,
              errorMessage:
                  'Doğrulama kodu geçersiz. Lütfen kontrol edip tekrar deneyin.',
            ),
          );
        }
      },
    );
  }

  Future<void> submitNewPassword(String newPassword) async {
    if (state.isBusy) return;

    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _resetPasswordUseCase(
      email: state.email,
      code: state.code,
      newPassword: newPassword,
    );
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(isLoading: false, errorMessage: failure.message),
      ),
      (_) => emit(state.copyWith(isLoading: false, isCompleted: true)),
    );
  }

  void goBackToEmailStep() {
    if (state.isBusy) return;
    _cancelResendTimer();
    emit(
      state.copyWith(
        step: ForgotPasswordStep.email,
        code: '',
        resendSecondsRemaining: 0,
        clearError: true,
        clearInfo: true,
      ),
    );
  }

  void clearError() {
    if (state.errorMessage != null) {
      emit(state.copyWith(clearError: true));
    }
  }

  void _startResendTimer() {
    _cancelResendTimer();
    if (resendCooldownSeconds <= 0) {
      emit(state.copyWith(resendSecondsRemaining: 0));
      return;
    }

    _resendTimer = Timer.periodic(resendTickDuration, (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      final next = state.resendSecondsRemaining - 1;
      if (next <= 0) {
        timer.cancel();
        _resendTimer = null;
        emit(state.copyWith(resendSecondsRemaining: 0));
      } else {
        emit(state.copyWith(resendSecondsRemaining: next));
      }
    });
  }

  void _cancelResendTimer() {
    _resendTimer?.cancel();
    _resendTimer = null;
  }

  @override
  Future<void> close() {
    _cancelResendTimer();
    return super.close();
  }
}
