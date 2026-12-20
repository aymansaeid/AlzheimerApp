import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/exceptions.dart';
import '../models/forgot_password_dto.dart';
import '../models/login_dto.dart';
import '../models/register_dto.dart';
import '../models/reset_password_dto.dart';
import '../models/verify_reset_code_dto.dart';

abstract class AuthRemoteDataSource {
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  });

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required int role,
    String? phone,
    String? profilePhotoUrl,
  });

  Future<void> updateFcmToken(String fcmToken);

  Future<void> forgotPassword({required String email});

  Future<bool> verifyResetCode({
    required String email,
    required String code,
  });

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });
}

@LazySingleton(as: AuthRemoteDataSource)
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio dio;

  AuthRemoteDataSourceImpl(this.dio);

  @override
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final loginDto = LoginDto(email: email, password: password);
      final response = await dio.post(
        '/api/Auth/login',
        data: loginDto.toJson(),
      );
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      throw ServerException(message: 'Sunucudan geçersiz bir yanıt alındı.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AuthRemoteDataSource.login',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required int role,
    String? phone,
    String? profilePhotoUrl,
  }) async {
    try {
      final registerDto = RegisterDto(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        role: role,
        profilePhotoUrl: profilePhotoUrl,
      );
      final response = await dio.post(
        '/api/Auth/register',
        data: registerDto.toJson(),
      );
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      throw ServerException(message: 'Sunucudan geçersiz bir yanıt alındı.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AuthRemoteDataSource.register',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> updateFcmToken(String fcmToken) async {
    try {
      await dio.put(
        '/api/Users/fcm-token',
        data: {'fcmToken': fcmToken},
      );
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AuthRemoteDataSource.updateFcmToken',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    try {
      final dto = ForgotPasswordDto(email: email);
      await dio.post('/api/Auth/forgot-password', data: dto.toJson());
    } on DioException catch (e, stack) {
      if (e.response?.statusCode == 503) {
        throw ServerException(
          message: 'E-posta gönderilemedi, tekrar deneyin',
          statusCode: 503,
          isConnectionError: true,
        );
      }
      throw ErrorHandler.handle(
        e,
        source: 'AuthRemoteDataSource.forgotPassword',
        stackTrace: stack,
      );
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AuthRemoteDataSource.forgotPassword',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<bool> verifyResetCode({
    required String email,
    required String code,
  }) async {
    try {
      final dto = VerifyResetCodeDto(email: email, code: code);
      final response = await dio.post(
        '/api/Auth/verify-reset-code',
        data: dto.toJson(),
      );
      if (response.data is Map<String, dynamic>) {
        return response.data['valid'] == true;
      }
      throw ServerException(message: 'Sunucudan geçersiz bir yanıt alındı.');
    } catch (e, stack) {
      throw _localizePasswordResetError(
        ErrorHandler.handle(
          e,
          source: 'AuthRemoteDataSource.verifyResetCode',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      final dto = ResetPasswordDto(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      await dio.post('/api/Auth/reset-password', data: dto.toJson());
    } catch (e, stack) {
      throw _localizePasswordResetError(
        ErrorHandler.handle(
          e,
          source: 'AuthRemoteDataSource.resetPassword',
          stackTrace: stack,
        ),
      );
    }
  }

  ServerException _localizePasswordResetError(ServerException exception) {
    final lower = exception.message.toLowerCase();
    String? localizedMessage;

    if (lower.contains('too many') ||
        lower.contains('attempts') ||
        lower.contains('cancelled') ||
        lower.contains('canceled')) {
      localizedMessage =
          'Çok fazla hatalı deneme yaptınız. Lütfen yeni bir kod isteyin.';
    } else if (lower.contains('invalid or has expired') ||
        (lower.contains('invalid') && lower.contains('code')) ||
        lower.contains('expired')) {
      localizedMessage = 'Doğrulama kodu geçersiz veya süresi dolmuş.';
    } else if (lower.contains('at least 6') ||
        (lower.contains('password') && lower.contains('short'))) {
      localizedMessage = 'Şifre en az 6 karakter olmalıdır.';
    }

    if (localizedMessage == null) return exception;
    return ServerException(
      message: localizedMessage,
      statusCode: exception.statusCode,
      isConnectionError: exception.isConnectionError,
    );
  }
}
