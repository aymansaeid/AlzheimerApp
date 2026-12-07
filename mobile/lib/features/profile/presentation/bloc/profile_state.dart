import 'package:equatable/equatable.dart';

import '../../domain/entities/profile_update_entity.dart';

class ProfileState extends Equatable {
  final bool isAvatarLoading;
  final bool isUpdatingProfile;
  final String? updatedProfilePhotoUrl;
  final bool avatarRemoved;
  final ProfileUpdateEntity? updatedProfile;
  final String? errorMessage;
  final String? permissionDeniedType;

  const ProfileState({
    this.isAvatarLoading = false,
    this.isUpdatingProfile = false,
    this.updatedProfilePhotoUrl,
    this.avatarRemoved = false,
    this.updatedProfile,
    this.errorMessage,
    this.permissionDeniedType,
  });

  ProfileState copyWith({
    bool? isAvatarLoading,
    bool? isUpdatingProfile,
    String? updatedProfilePhotoUrl,
    bool clearUpdatedProfilePhotoUrl = false,
    bool? avatarRemoved,
    ProfileUpdateEntity? updatedProfile,
    bool clearUpdatedProfile = false,
    String? errorMessage,
    bool clearError = false,
    String? permissionDeniedType,
    bool clearPermissionDenied = false,
  }) {
    return ProfileState(
      isAvatarLoading: isAvatarLoading ?? this.isAvatarLoading,
      isUpdatingProfile: isUpdatingProfile ?? this.isUpdatingProfile,
      updatedProfilePhotoUrl: clearUpdatedProfilePhotoUrl
          ? null
          : (updatedProfilePhotoUrl ?? this.updatedProfilePhotoUrl),
      avatarRemoved: avatarRemoved ?? false,
      updatedProfile: clearUpdatedProfile
          ? null
          : (updatedProfile ?? this.updatedProfile),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      permissionDeniedType: clearPermissionDenied
          ? null
          : (permissionDeniedType ?? this.permissionDeniedType),
    );
  }

  @override
  List<Object?> get props => [
    isAvatarLoading,
    isUpdatingProfile,
    updatedProfilePhotoUrl,
    avatarRemoved,
    updatedProfile,
    errorMessage,
    permissionDeniedType,
  ];
}
