import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:mobile/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:mobile/features/auth/domain/usecases/reset_password_usecase.dart';
import 'package:mobile/features/auth/domain/usecases/verify_reset_code_usecase.dart';
import 'package:mobile/features/auth/presentation/cubit/forgot_password_cubit.dart';
import 'package:mobile/features/auth/presentation/widgets/forgot_password/forgot_password_bottom_sheet.dart';
import 'package:mobile/features/auth/presentation/widgets/forgot_password/otp_code_input.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Either<Failure, void>> forgotPassword(String email) async =>
      const Right(null);

  @override
  Future<Either<Failure, bool>> verifyResetCode({
    required String email,
    required String code,
  }) async =>
      const Right(true);

  @override
  Future<Either<Failure, void>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async =>
      const Right(null);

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

void main() {
  testWidgets(
    'completes 3-step forgot password flow with validation and returns email',
    (tester) async {
      final repo = _FakeAuthRepository();
      final cubit = ForgotPasswordCubit(
        ForgotPasswordUseCase(repo),
        VerifyResetCodeUseCase(repo),
        ResetPasswordUseCase(repo),
      )
        ..resendCooldownSeconds = 60
        ..resendTickDuration = const Duration(seconds: 60);

      String? returnedEmail;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  returnedEmail = await showForgotPasswordBottomSheet(
                    context,
                    initialEmail: 'gecersiz-mail',
                    cubit: cubit,
                  );
                },
                child: const Text('Aç'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();

      // Step 1: Invalid prefilled email triggers regex error
      expect(find.text('Şifremi Unuttum'), findsOneWidget);
      await tester.tap(find.text('Doğrulama Kodu Gönder'));
      await tester.pump();
      expect(find.text('Geçerli bir e-posta adresi giriniz'), findsOneWidget);

      // Valid email transitions to Step 2
      await tester.enterText(find.byType(TextFormField), 'ayse@gmail.com');
      await tester.tap(find.text('Doğrulama Kodu Gönder'));
      await tester.pumpAndSettle();

      expect(find.text('Doğrulama Kodu'), findsOneWidget);
      expect(find.textContaining('Spam'), findsOneWidget);
      expect(find.text('E-postayı değiştir'), findsOneWidget);
      expect(find.text('Tekrar gönder (60 sn)'), findsOneWidget);

      // Step 2: Paste 6-digit OTP into first box
      final otpFields = find.byType(TextField);
      expect(otpFields, findsNWidgets(6));
      await tester.enterText(otpFields.first, '482913');
      await tester.pump();

      await tester.tap(find.text('Kodu Doğrula'));
      await tester.pumpAndSettle();

      // Step 3: Password mismatch validation + visibility toggle
      expect(find.text('Yeni Şifre Belirle'), findsOneWidget);
      final passwordFields = find.byType(TextFormField);
      expect(passwordFields, findsNWidgets(2));

      await tester.enterText(passwordFields.at(0), '12345');
      await tester.enterText(passwordFields.at(1), '123456');
      await tester.tap(find.text('Şifreyi Güncelle'));
      await tester.pump();

      expect(find.text('Şifre en az 6 karakter olmalıdır'), findsOneWidget);
      expect(find.text('Şifreler eşleşmiyor'), findsOneWidget);

      // Toggle visibility icon on first password field
      final visibilityIcons = find.byIcon(Icons.visibility_outlined);
      expect(visibilityIcons, findsNWidgets(2));
      await tester.tap(visibilityIcons.first);
      await tester.pump();
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

      // Valid matching passwords close sheet and return email
      await tester.enterText(passwordFields.at(0), 'yeniSifre123');
      await tester.enterText(passwordFields.at(1), 'yeniSifre123');
      await tester.tap(find.text('Şifreyi Güncelle'));
      await tester.pumpAndSettle();

      expect(returnedEmail, 'ayse@gmail.com');
      expect(find.text('Yeni Şifre Belirle'), findsNothing);

      await cubit.close();
    },
  );

  testWidgets(
    'OtpCodeInput clears current cell first, then moves focus to previous cell on second delete',
    (tester) async {
      String latestCode = '';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: OtpCodeInput(
              onChanged: (code) => latestCode = code,
            ),
          ),
        ),
      );

      final otpFields = find.byType(TextField);
      expect(otpFields, findsNWidgets(6));

      await tester.enterText(otpFields.at(0), '4');
      await tester.pump();
      await tester.enterText(otpFields.at(1), '5');
      await tester.pump();
      expect(latestCode, '45');

      // Focus cell 1 and delete once: clears cell 1 and stays on cell 1
      await tester.tap(otpFields.at(1));
      await tester.pump();
      await tester.enterText(otpFields.at(1), '');
      await tester.pump();

      expect(latestCode, '4');
      expect(
        tester.widget<TextField>(otpFields.at(1)).focusNode?.hasFocus,
        isTrue,
      );

      // Delete again on empty cell 1: moves focus to cell 0 without erasing '4'
      await tester.enterText(otpFields.at(1), '');
      await tester.pump();

      expect(latestCode, '4');
      expect(
        tester.widget<TextField>(otpFields.at(0)).focusNode?.hasFocus,
        isTrue,
      );
    },
  );
}
