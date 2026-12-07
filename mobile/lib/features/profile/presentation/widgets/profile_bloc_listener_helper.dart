import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_event.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import 'profile_avatar_handler.dart';

void handleProfileBlocCommonSideEffects(
  BuildContext context,
  ProfileState profileState,
) {
  if (profileState.updatedProfilePhotoUrl != null) {
    context.read<AuthBloc>().add(
      AuthProfilePhotoUpdated(profileState.updatedProfilePhotoUrl),
    );
  } else if (profileState.avatarRemoved) {
    context.read<AuthBloc>().add(const AuthProfilePhotoUpdated(null));
  }

  if (profileState.errorMessage != null) {
    AppSnackBar.showError(context, profileState.errorMessage!);
  }

  if (profileState.permissionDeniedType != null) {
    showProfilePermissionDialog(context, profileState.permissionDeniedType!);
    context.read<ProfileBloc>().add(const ProfilePermissionWarningCleared());
  }
}
