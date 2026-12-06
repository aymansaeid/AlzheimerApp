import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/cache/app_image_cache_manager.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/features/auth/data/models/refresh_token_response.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/memory_content/features/feed/domain/repositories/file_storage_repository.dart';

import '../../domain/entities/profile_update_entity.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';

@LazySingleton(as: ProfileRepository)
class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource _remoteDataSource;
  final FileStorageRepository _fileStorageRepository;
  final FlutterSecureStorage _secureStorage;

  ProfileRepositoryImpl(
    this._remoteDataSource,
    this._fileStorageRepository,
    this._secureStorage,
  );

  @override
  Future<Either<Failure, ProfileUpdateEntity>> updateProfile(
    ProfileUpdateEntity user,
  ) async {
    try {
      final updatedUser = await _remoteDataSource.updateProfile(user);

      // Refresh JWT token if email or fullName changed (JWT claims contain them)
      if (user.email != null || user.fullName != null) {
        final currentToken = await _secureStorage.read(key: 'jwt_token');
        if (currentToken != null && currentToken.isNotEmpty) {
          final refreshResult = await _remoteDataSource.refreshMyToken(
            currentToken,
          );
          if (refreshResult != null) {
            await syncRefreshedSession(
              response: refreshResult,
              secureStorage: _secureStorage,
              authBloc: getIt<AuthBloc>(),
            );
          }
        }
      }

      // Keep local phone cache in sync
      if (user.phone != null) {
        if (user.phone!.isEmpty) {
          await _secureStorage.delete(key: 'user_phone');
        } else {
          await _secureStorage.write(key: 'user_phone', value: user.phone);
        }
      }

      return Right(updatedUser);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'ProfileRepositoryImpl.updateProfile',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, String>> addProfilePicture({
    required File imageFile,
    required String userId,
  }) async {
    try {
      final ext = imageFile.path.split('.').last.toLowerCase();
      final fileName =
          'avatar_${userId}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final downloadUrl = await _fileStorageRepository.uploadFile(
        file: imageFile,
        fileName: fileName,
        folderPath: 'profile_pictures',
      );

      final previousUrl = await _secureStorage.read(key: 'user_avatar_url');

      await _remoteDataSource.updateProfile(
        ProfileUpdateEntity(profilePhotoUrl: downloadUrl),
      );
      await _secureStorage.write(key: 'user_avatar_url', value: downloadUrl);

      if (previousUrl != null &&
          previousUrl.isNotEmpty &&
          previousUrl != downloadUrl) {
        await AppImageCacheManager.evictUrl(previousUrl);
      }

      return Right(downloadUrl);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'ProfileRepositoryImpl.addProfilePicture',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> removeProfilePicture(
    String currentProfilePhotoUrl,
  ) async {
    try {
      await _fileStorageRepository.deleteFile(currentProfilePhotoUrl);
      await _remoteDataSource.updateProfile(
        const ProfileUpdateEntity(profilePhotoUrl: ''),
      );
      await _secureStorage.delete(key: 'user_avatar_url');
      await AppImageCacheManager.evictUrl(currentProfilePhotoUrl);
      return const Right(null);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'ProfileRepositoryImpl.removeProfilePicture',
          stackTrace: stack,
        ),
      );
    }
  }
}
