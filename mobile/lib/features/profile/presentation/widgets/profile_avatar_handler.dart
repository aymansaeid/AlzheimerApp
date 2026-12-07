import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/services/permission_service.dart';
import 'package:mobile/core/widgets/image_preview_dialog.dart';
import 'package:mobile/core/widgets/profile_picture_options_sheet.dart';

import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';

/// Opens the native profile picture action sheet and dispatches the selected
/// event to [ProfileBloc].
Future<void> handleProfileAvatarTap(
  BuildContext context, {
  required String userId,
  required String? currentProfilePhotoUrl,
}) async {
  final hasPhoto =
      currentProfilePhotoUrl != null && currentProfilePhotoUrl.isNotEmpty;
  final action = await showProfilePictureOptionsSheet(
    context,
    hasPhoto: hasPhoto,
  );
  if (action == null || !context.mounted) return;

  final profileBloc = context.read<ProfileBloc>();

  switch (action) {
    case ProfilePictureAction.view:
      if (hasPhoto) {
        await ImagePreviewDialog.show(
          context,
          imageSource: currentProfilePhotoUrl,
          isLocalFile: false,
        );
      }
      break;
    case ProfilePictureAction.camera:
      profileBloc.add(
        ProfilePicturePickRequested(
          source: ImageSource.camera,
          userId: userId,
          currentProfilePhotoUrl: currentProfilePhotoUrl,
        ),
      );
      break;
    case ProfilePictureAction.gallery:
      profileBloc.add(
        ProfilePicturePickRequested(
          source: ImageSource.gallery,
          userId: userId,
          currentProfilePhotoUrl: currentProfilePhotoUrl,
        ),
      );
      break;
    case ProfilePictureAction.remove:
      if (hasPhoto) {
        profileBloc.add(
          ProfilePictureRemoveRequested(
            currentProfilePhotoUrl: currentProfilePhotoUrl,
          ),
        );
      }
      break;
  }
}

/// Shows a dialog guiding the user to app settings when camera/gallery
/// permission is denied.
void showProfilePermissionDialog(BuildContext context, String type) {
  final label = type == 'camera' ? 'kamera' : 'galeri';
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('İzin Gerekli'),
      content: Text(
        'Profil fotoğrafı seçmek için $label izni vermeniz gerekiyor.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('İptal'),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            getIt<PermissionService>().openSettings();
          },
          child: const Text('Ayarlara Git'),
        ),
      ],
    ),
  );
}
