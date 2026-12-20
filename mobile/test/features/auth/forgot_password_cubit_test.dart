import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mobile/core/errors/exceptions.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:mobile/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:mobile/features/auth/domain/usecases/reset_password_usecase.dart';
import 'package:mobile/features/auth/domain/usecases/verify_reset_code_usecase.dart';
import 'package:mobile/features/auth/presentation/cubit/forgot_password_cubit.dart';
import 'package:mobile/features/auth/presentation/cubit/forgot_password_state.dart';

class _FakeAuthRepository implements AuthRepository {
  Either<Failure, void> forgotResult = const Right(null);
  Either<Failure, bool> verifyResult = const Right(true);
  Either<Failure, void> resetResult = const Right(null);

  int forgotCalls = 0;
  int verifyCalls = 0;
  int resetCalls = 0;

  String? lastEmail;
  String? lastCode;
  String? lastNewPassword;

  @override
  Future<Either<Failure, void>> forgotPassword(String email) async {
    forgotCalls++;
    lastEmail = email;
    return forgotResult;
  }

  @override
  Future<Either<Failure, bool>> verifyResetCode({
    required String email,
    required String code,
  }) async {
    verifyCalls++;
    lastEmail = email;
    lastCode = code;
    return verifyResult;
  }

  @override
  Future<Either<Failure, void>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    resetCalls++;
    lastEmail = email;
    lastCode = code;
    lastNewPassword = newPassword;
    return resetResult;
  }

  @override
  Future<Either<Failure, User>> checkAuthStatus() =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, User>> login(String email, String password) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> logout() => throw UnimplementedError();

  @override
  Future<Either<Failure, User>> register(
    String email,
    String password,
    String fullName,
    String phone,
    int role, {
    String? profilePhotoUrl,
  }) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> updateFcmToken(String fcmToken) =>
      throw UnimplementedError();
}

class _FixedJsonAdapter implements HttpClientAdapter {
  final int statusCode;
  final Map<String, dynamic> body;

  _FixedJsonAdapter(this.statusCode, this.body);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeAuthRepository repo;
  late ForgotPasswordCubit cubit;

  setUp(() {
    repo = _FakeAuthRepository();
    cubit = ForgotPasswordCubit(
      ForgotPasswordUseCase(repo),
      VerifyResetCodeUseCase(repo),
      ResetPasswordUseCase(repo),
    )
      ..resendTickDuration = const Duration(milliseconds: 20)
      ..resendCooldownSeconds = 2;
  });

  tearDown(() async {
    await cubit.close();
  });

  test('sendResetCode transitions to code step and counts down timer', () async {
    await cubit.sendResetCode('  ayse@gmail.com  ');

    expect(repo.forgotCalls, 1);
    expect(repo.lastEmail, 'ayse@gmail.com');
    expect(cubit.state.step, ForgotPasswordStep.code);
    expect(cubit.state.email, 'ayse@gmail.com');
    expect(cubit.state.resendSecondsRemaining, 2);
    expect(cubit.state.infoMessage, isNotNull);
    expect(cubit.state.errorMessage, isNull);

    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(cubit.state.resendSecondsRemaining, 0);
    expect(cubit.state.canResend, isTrue);
  });

  test('sendResetCode stays on email step on 503 failure', () async {
    repo.forgotResult = const Left(
      ServerFailure(
        'E-posta gönderilemedi, tekrar deneyin',
        statusCode: 503,
        isConnectionError: true,
      ),
    );

    await cubit.sendResetCode('ayse@gmail.com');

    expect(cubit.state.step, ForgotPasswordStep.email);
    expect(
      cubit.state.errorMessage,
      'E-posta gönderilemedi, tekrar deneyin',
    );
    expect(cubit.state.resendSecondsRemaining, 0);
  });

  test('resendCode is blocked during cooldown and works after', () async {
    await cubit.sendResetCode('ayse@gmail.com');
    expect(repo.forgotCalls, 1);

    await cubit.resendCode();
    expect(repo.forgotCalls, 1);

    await Future<void>.delayed(const Duration(milliseconds: 80));
    await cubit.resendCode();

    expect(repo.forgotCalls, 2);
    expect(cubit.state.resendSecondsRemaining, 2);
  });

  test('verifyCode transitions to newPassword step when valid is true', () async {
    await cubit.sendResetCode('ayse@gmail.com');
    await cubit.verifyCode('482913');

    expect(repo.verifyCalls, 1);
    expect(repo.lastCode, '482913');
    expect(cubit.state.step, ForgotPasswordStep.newPassword);
    expect(cubit.state.code, '482913');
    expect(cubit.state.errorMessage, isNull);
    expect(cubit.state.resendSecondsRemaining, 0);
  });

  test('verifyCode shows error when valid is false', () async {
    await cubit.sendResetCode('ayse@gmail.com');
    repo.verifyResult = const Right(false);

    await cubit.verifyCode('123456');

    expect(cubit.state.step, ForgotPasswordStep.code);
    expect(cubit.state.errorMessage, isNotNull);
  });

  test('verifyCode shows backend error on failure', () async {
    await cubit.sendResetCode('ayse@gmail.com');
    repo.verifyResult = const Left(
      ServerFailure('Kod hatalı. Kalan deneme: 3', statusCode: 400),
    );

    await cubit.verifyCode('000000');

    expect(cubit.state.step, ForgotPasswordStep.code);
    expect(cubit.state.errorMessage, 'Kod hatalı. Kalan deneme: 3');
  });

  test('goBackToEmailStep resets step, code and stops timer', () async {
    await cubit.sendResetCode('ayse@gmail.com');
    cubit.goBackToEmailStep();

    expect(cubit.state.step, ForgotPasswordStep.email);
    expect(cubit.state.code, '');
    expect(cubit.state.resendSecondsRemaining, 0);
    expect(cubit.state.infoMessage, isNull);
    expect(cubit.state.errorMessage, isNull);
  });

  test('submitNewPassword completes flow on success', () async {
    await cubit.sendResetCode('ayse@gmail.com');
    await cubit.verifyCode('482913');
    await cubit.submitNewPassword('yeniSifre123');

    expect(repo.resetCalls, 1);
    expect(repo.lastEmail, 'ayse@gmail.com');
    expect(repo.lastCode, '482913');
    expect(repo.lastNewPassword, 'yeniSifre123');
    expect(cubit.state.isCompleted, isTrue);
  });

  test('submitNewPassword sets errorMessage on failure', () async {
    await cubit.sendResetCode('ayse@gmail.com');
    await cubit.verifyCode('482913');
    repo.resetResult = const Left(
      ServerFailure('Kodun süresi doldu', statusCode: 400),
    );

    await cubit.submitNewPassword('yeniSifre123');

    expect(cubit.state.isCompleted, isFalse);
    expect(cubit.state.errorMessage, 'Kodun süresi doldu');
  });

  test('localizes invalid/expired backend error for verify and reset', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = _FixedJsonAdapter(
        400,
        {'error': 'The code is invalid or has expired.'},
      );
    final dataSource = AuthRemoteDataSourceImpl(dio);

    await expectLater(
      dataSource.verifyResetCode(email: 'ayse@gmail.com', code: '000000'),
      throwsA(
        isA<ServerException>().having(
          (e) => e.message,
          'message',
          'Doğrulama kodu geçersiz veya süresi dolmuş.',
        ),
      ),
    );

    await expectLater(
      dataSource.resetPassword(
        email: 'ayse@gmail.com',
        code: '000000',
        newPassword: 'yeniSifre123',
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.message,
          'message',
          'Doğrulama kodu geçersiz veya süresi dolmuş.',
        ),
      ),
    );
  });
}
