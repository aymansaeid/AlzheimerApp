import 'package:equatable/equatable.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/entities/profile_update_entity.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class ProfilePicturePickRequested extends ProfileEvent {
  final ImageSource source;
  final String userId;
  final String? currentProfilePhotoUrl;

  const ProfilePicturePickRequested({
    required this.source,
    required this.userId,
    this.currentProfilePhotoUrl,
  });

  @override
  List<Object?> get props => [source, userId, currentProfilePhotoUrl];
}

class ProfilePictureRemoveRequested extends ProfileEvent {
  final String currentProfilePhotoUrl;

  const ProfilePictureRemoveRequested({required this.currentProfilePhotoUrl});

  @override
  List<Object?> get props => [currentProfilePhotoUrl];
}

class ProfileUpdateRequested extends ProfileEvent {
  final ProfileUpdateEntity user;

  const ProfileUpdateRequested({required this.user});

  @override
  List<Object?> get props => [user];
}

class ProfilePermissionWarningCleared extends ProfileEvent {
  const ProfilePermissionWarningCleared();
}
