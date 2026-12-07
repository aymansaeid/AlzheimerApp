import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/features/auth/data/models/refresh_token_response.dart';

import '../../domain/entities/profile_update_entity.dart';

abstract class ProfileRemoteDataSource {
  Future<ProfileUpdateEntity> updateProfile(ProfileUpdateEntity user);
  Future<RefreshTokenResponse?> refreshMyToken(String currentToken);
}

@LazySingleton(as: ProfileRemoteDataSource)
class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final Dio dio;

  ProfileRemoteDataSourceImpl(this.dio);

  @override
  Future<ProfileUpdateEntity> updateProfile(ProfileUpdateEntity user) async {
    try {
      final body = <String, dynamic>{
        if (user.fullName != null) 'fullName': user.fullName,
        if (user.phone != null) 'phone': user.phone,
        if (user.email != null) 'email': user.email,
        if (user.currentPassword != null)
          'currentPassword': user.currentPassword,
        if (user.newPassword != null) 'newPassword': user.newPassword,
        if (user.profilePhotoUrl != null)
          'profilePhotoUrl': user.profilePhotoUrl,
      };

      final response = await dio.put('/api/Users/me', data: body);

      if (response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        return ProfileUpdateEntity(
          fullName: data['fullName']?.toString() ?? user.fullName,
          email: data['email']?.toString() ?? user.email,
          phone:
              (data['phone'] ?? data['phoneNumber'])?.toString() ?? user.phone,
          profilePhotoUrl:
              (data['profilePhotoUrl'])?.toString() ?? user.profilePhotoUrl,
        );
      }

      return user;
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'ProfileRemoteDataSource.updateProfile',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<RefreshTokenResponse?> refreshMyToken(String currentToken) async {
    try {
      final response = await dio.post(
        '/api/Auth/refresh-my-token',
        options: Options(
          headers: {
            'Authorization': 'Bearer $currentToken',
            'Accept': '*/*',
          },
        ),
        data: '',
      );

      if (response.statusCode == 200 && response.data != null) {
        return RefreshTokenResponse.fromDynamic(response.data);
      }
      return null;
    } catch (e) {
      debugPrint('ProfileRemoteDataSource [refreshMyToken] Error: $e');
      return null;
    }
  }
}
