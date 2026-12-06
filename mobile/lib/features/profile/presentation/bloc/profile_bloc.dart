import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/services/media_service.dart';
import 'package:mobile/core/services/permission_service.dart';

import '../../domain/usecases/add_profile_picture_usecase.dart';
import '../../domain/usecases/remove_profile_picture_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import 'profile_event.dart';
import 'profile_state.dart';

@injectable
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final AddProfilePictureUseCase _addProfilePictureUseCase;
  final RemoveProfilePictureUseCase _removeProfilePictureUseCase;
  final UpdateProfileUseCase _updateProfileUseCase;
  final MediaService _mediaService;
  final PermissionService _permissionService;

  ProfileBloc(
    this._addProfilePictureUseCase,
    this._removeProfilePictureUseCase,
    this._updateProfileUseCase,
    this._mediaService,
    this._permissionService,
  ) : super(const ProfileState()) {
    on<ProfilePicturePickRequested>(_onPicturePickRequested);
    on<ProfilePictureRemoveRequested>(_onPictureRemoveRequested);
    on<ProfileUpdateRequested>(_onProfileUpdateRequested);
    on<ProfilePermissionWarningCleared>(_onPermissionWarningCleared);
  }

  Future<void> _onPicturePickRequested(
    ProfilePicturePickRequested event,
    Emitter<ProfileState> emit,
  ) async {
    if (state.isAvatarLoading) return;

    emit(
      state.copyWith(
        isAvatarLoading: true,
        clearError: true,
        clearPermissionDenied: true,
        clearUpdatedProfilePhotoUrl: true,
      ),
    );

    try {
      final hasPermission = event.source == ImageSource.camera
          ? await _permissionService.requestCameraPermission()
          : await _permissionService.requestGalleryPermission();

      if (!hasPermission) {
        emit(
          state.copyWith(
            isAvatarLoading: false,
            permissionDeniedType: event.source == ImageSource.camera
                ? 'camera'
                : 'gallery',
          ),
        );
        return;
      }

      final imageFile = await _mediaService.pickAndCropImage(
        source: event.source,
        preset: MediaImagePreset.avatar,
      );
      if (imageFile == null) {
        emit(state.copyWith(isAvatarLoading: false));
        return;
      }

      final result = await _addProfilePictureUseCase(
        imageFile: imageFile,
        userId: event.userId,
        currentProfilePhotoUrl: event.currentProfilePhotoUrl,
      );

      result.fold(
        (failure) => emit(
          state.copyWith(
            isAvatarLoading: false,
            errorMessage: failure.message,
          ),
        ),
        (newUrl) => emit(
          state.copyWith(
            isAvatarLoading: false,
            updatedProfilePhotoUrl: newUrl,
            avatarRemoved: false,
          ),
        ),
      );
    } catch (e, stack) {
      final handled = ErrorHandler.handle(
        e,
        source: 'ProfileBloc._onPicturePickRequested',
        stackTrace: stack,
        fallbackMessage: 'Profil fotoğrafı güncellenemedi. Lütfen tekrar deneyin.',
      );
      emit(
        state.copyWith(
          isAvatarLoading: false,
          errorMessage: handled.message,
        ),
      );
    }
  }

  Future<void> _onPictureRemoveRequested(
    ProfilePictureRemoveRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isAvatarLoading: true, clearError: true));

    final result = await _removeProfilePictureUseCase(
      event.currentProfilePhotoUrl,
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          isAvatarLoading: false,
          errorMessage: failure.message,
        ),
      ),
      (_) => emit(
        state.copyWith(
          isAvatarLoading: false,
          clearUpdatedProfilePhotoUrl: true,
          avatarRemoved: true,
        ),
      ),
    );
  }

  Future<void> _onProfileUpdateRequested(
    ProfileUpdateRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(
      state.copyWith(
        isUpdatingProfile: true,
        clearError: true,
        clearUpdatedProfile: true,
      ),
    );

    final result = await _updateProfileUseCase(event.user);

    result.fold(
      (failure) => emit(
        state.copyWith(
          isUpdatingProfile: false,
          errorMessage: failure.message,
        ),
      ),
      (updatedUser) => emit(
        state.copyWith(
          isUpdatingProfile: false,
          updatedProfile: updatedUser,
        ),
      ),
    );
  }

  void _onPermissionWarningCleared(
    ProfilePermissionWarningCleared event,
    Emitter<ProfileState> emit,
  ) {
    emit(state.copyWith(clearPermissionDenied: true));
  }
}
