import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import '../../../../core/cache/app_audio_cache_manager.dart';
import '../../../../core/cache/app_image_cache_manager.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/error_handler.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/app_audio_player_service.dart';
import '../../../notifications/data/datasources/notification_remote_data_source.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/user_model.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final FlutterSecureStorage secureStorage;
  final NotificationRemoteDataSource fcmRemoteDataSource;

  AuthRepositoryImpl(
    this.remoteDataSource,
    this.secureStorage,
    this.fcmRemoteDataSource,
  );

  @override
  Future<Either<Failure, User>> login(String email, String password) async {
    try {
      final data = await remoteDataSource.login(
        email: email,
        password: password,
      );

      final userJson = data['user'] as Map<String, dynamic>;
      final user = UserModel.fromJson(userJson);
      final token = (data['token']) as String;

      if (token.isNotEmpty) {
        // Store the token and user info in secure storage
        try {
          await secureStorage.write(key: 'jwt_token', value: token);
          await secureStorage.write(key: 'user_id', value: user.id);
          if (user.phone != null && user.phone!.isNotEmpty) {
            await secureStorage.write(key: 'user_phone', value: user.phone);
          } else {
            await secureStorage.delete(key: 'user_phone');
          }
          if (user.profilePhotoUrl != null &&
              user.profilePhotoUrl!.isNotEmpty) {
            await secureStorage.write(
              key: 'user_avatar_url',
              value: user.profilePhotoUrl,
            );
          } else {
            await secureStorage.delete(key: 'user_avatar_url');
          }
        } catch (e) {
          debugPrint('Login: Exception while writing to secure storage: $e');
        }
      }

      unawaited(_syncFcmToken());

      return Right(user);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'AuthRepositoryImpl.login',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, User>> register(
    String email,
    String password,
    String fullName,
    String phone,
    int role, {
    String? profilePhotoUrl,
  }) async {
    try {
      final data = await remoteDataSource.register(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
        phone: phone,
        profilePhotoUrl: profilePhotoUrl,
      );

      // Automatically log in the user using the credentials they just signed up with
      // to obtain the actual JWT token and real user profile
      final loginResult = await login(email, password);

      return await loginResult.fold((failure) {
        // If auto-login fails, fall back to parsing local inputs to prevent registration crash
        final userJson = Map<String, dynamic>.from(data);
        userJson['role'] = role;
        userJson['fullName'] = fullName;
        userJson['email'] = email;
        userJson['id'] = data['userId'] ?? data['id'] ?? '';
        if (profilePhotoUrl != null && profilePhotoUrl.isNotEmpty) {
          userJson['profilePhotoUrl'] = profilePhotoUrl;
        }

        final user = UserModel.fromJson(userJson);
        return Right(user);
      }, (user) => Right(user));
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'AuthRepositoryImpl.register',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, User>> checkAuthStatus() async {
    String? token;

    // 1. Read the token from secure storage
    try {
      token = await secureStorage.read(key: 'jwt_token');
      debugPrint(
        'CheckAuthStatus: Stored Token: ${token != null ? "FOUND (Length: ${token.length})" : "NULL"}',
      );
    } catch (e) {
      debugPrint('CheckAuthStatus: Exception while reading secure storage: $e');
      return const Left(
        CacheFailure('Yerel depolama okunurken bir hata oluştu.'),
      );
    }

    // If there is no token, return a AuthFailure indicating that the user is not authenticated
    if (token == null || token.isEmpty) {
      debugPrint('CheckAuthStatus: No token found in secure storage.');
      return Left(AuthFailure('Oturum bulunamadı.'));
    }

    // 2. Token exists, check if it is expired
    try {
      if (JwtDecoder.isExpired(token)) {
        debugPrint('CheckAuthStatus: Token is expired. Deleting...');
        await _safeDeleteToken();
        return Left(AuthFailure('Oturum süresi doldu.'));
      }
    } catch (e) {
      debugPrint('CheckAuthStatus: Exception during expiry check: $e');
      await _safeDeleteToken();
      return Left(AuthFailure('Geçersiz token formatı.'));
    }

    // 3. Payload decoding and mapping
    try {
      const roleClaimKey =
          'http://schemas.microsoft.com/ws/2008/06/identity/claims/role';

      final payload = JwtDecoder.decode(token);

      final rawRole = (payload[roleClaimKey] ?? 'Patient')
          .toString()
          .toLowerCase();
      String mappedRole = 'patient';
      if (rawRole == 'follower' || rawRole == 'caregiver' || rawRole == '1') {
        mappedRole = 'caregiver';
      } else if (rawRole == 'admin' || rawRole == '2') {
        mappedRole = 'admin';
      } else {
        mappedRole = 'patient';
      }

      final storedPhone = await secureStorage.read(key: 'user_phone');
      final storedProfilePhotoUrl = await secureStorage.read(key: 'user_avatar_url');
      final payloadPhone =
          payload['phone'] ?? payload['phoneNumber'] ?? payload['phone_number'];
      final resolvedPhone = (storedPhone != null && storedPhone.isNotEmpty)
          ? storedPhone
          : payloadPhone?.toString();

      final user = UserModel(
        id: payload['sub'] ?? '',
        email: payload['email'] ?? '',
        fullName: payload['FullName'] ?? '',
        phone: resolvedPhone,
        profilePhotoUrl: storedProfilePhotoUrl,
        role: mappedRole,
        isActive: true,
        createdAt: DateTime.now(),
      );

      // 4. Sync FCM token in the background
      unawaited(_syncFcmToken());

      return Right(user);
    } catch (e) {
      debugPrint(
        'CheckAuthStatus: Exception during token payload decoding: $e',
      );
      await _safeDeleteToken();
      return Left(AuthFailure('Oturum verisi çözümlenemedi.'));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await _safeDeleteToken();
      // Çıkış yaparken aktif ses oynatımını durdur ve tüm pozisyonları sıfırla.
      if (getIt.isRegistered<AppAudioPlayerService>()) {
        await getIt<AppAudioPlayerService>().stop(clearSavedPositions: true);
      }
      await AppImageCacheManager.clearAll();
      await AppAudioCacheManager.clearAll();
      return const Right(null);
    } catch (e) {
      debugPrint('Logout: Exception while clearing session: $e');
      return const Left(CacheFailure('Çıkış yapılırken bir hata oluştu.'));
    }
  }

  Future<void> _safeDeleteToken() async {
    try {
      await secureStorage.delete(key: 'jwt_token');
      await secureStorage.delete(key: 'user_id');
      await secureStorage.delete(key: 'user_phone');
      await secureStorage.delete(key: 'user_avatar_url');
      await secureStorage.delete(key: 'selected_patient_id');
    } catch (e) {
      debugPrint('Error deleting token: $e');
    }
  }

  @override
  Future<Either<Failure, void>> updateFcmToken(String fcmToken) async {
    try {
      await remoteDataSource.updateFcmToken(fcmToken);
      return const Right(null);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'AuthRepositoryImpl.updateFcmToken',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> forgotPassword(String email) async {
    try {
      await remoteDataSource.forgotPassword(email: email);
      return const Right(null);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'AuthRepositoryImpl.forgotPassword',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, bool>> verifyResetCode({
    required String email,
    required String code,
  }) async {
    try {
      final isValid = await remoteDataSource.verifyResetCode(
        email: email,
        code: code,
      );
      return Right(isValid);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'AuthRepositoryImpl.verifyResetCode',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await remoteDataSource.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      return const Right(null);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'AuthRepositoryImpl.resetPassword',
          stackTrace: stack,
        ),
      );
    }
  }

  Future<void> _syncFcmToken() async {
    try {
      final fcmToken = await fcmRemoteDataSource.getToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await updateFcmToken(fcmToken);
      }
    } catch (e) {
      debugPrint('Error syncing FCM token: $e');
    }
  }
}
