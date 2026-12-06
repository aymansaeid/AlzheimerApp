import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

enum ProfilePictureAction {
  view,
  camera,
  gallery,
  remove,
}

/// Shows a platform-native bottom modal sheet for profile picture actions.
///
/// When [hasPhoto] is false, shows Camera and Gallery options.
/// When [hasPhoto] is true, also shows View and Remove options.
Future<ProfilePictureAction?> showProfilePictureOptionsSheet(
  BuildContext context, {
  required bool hasPhoto,
  String title = 'Profil Fotoğrafı',
}) {
  if (Platform.isIOS) {
    return showCupertinoModalPopup<ProfilePictureAction>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          if (hasPhoto)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop(ProfilePictureAction.view),
              child: const Text('Fotoğrafı Gör'),
            ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(ProfilePictureAction.camera),
            child: const Text('Fotoğraf Çek'),
          ),
          CupertinoActionSheetAction(
            onPressed: () =>
                Navigator.of(ctx).pop(ProfilePictureAction.gallery),
            child: const Text('Galeriden Seç'),
          ),
          if (hasPhoto)
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () =>
                  Navigator.of(ctx).pop(ProfilePictureAction.remove),
              child: const Text('Fotoğrafı Kaldır'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('İptal'),
        ),
      ),
    );
  }

  final theme = Theme.of(context);
  return showModalBottomSheet<ProfilePictureAction>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (hasPhoto)
            ListTile(
              leading: Icon(
                Icons.visibility_outlined,
                color: theme.colorScheme.primary,
              ),
              title: const Text('Fotoğrafı Gör'),
              onTap: () => Navigator.of(ctx).pop(ProfilePictureAction.view),
            ),
          ListTile(
            leading: Icon(
              Icons.camera_alt_outlined,
              color: theme.colorScheme.primary,
            ),
            title: const Text('Fotoğraf Çek'),
            onTap: () => Navigator.of(ctx).pop(ProfilePictureAction.camera),
          ),
          ListTile(
            leading: Icon(
              Icons.photo_library_outlined,
              color: theme.colorScheme.primary,
            ),
            title: const Text('Galeriden Seç'),
            onTap: () => Navigator.of(ctx).pop(ProfilePictureAction.gallery),
          ),
          if (hasPhoto)
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: theme.colorScheme.error,
              ),
              title: Text(
                'Fotoğrafı Kaldır',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              onTap: () => Navigator.of(ctx).pop(ProfilePictureAction.remove),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
