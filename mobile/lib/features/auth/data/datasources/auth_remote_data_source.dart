import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/exceptions.dart';
import '../models/login_dto.dart';
import '../models/register_dto.dart';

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
}
