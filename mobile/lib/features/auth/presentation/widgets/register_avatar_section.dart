import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/profile_picture_widget.dart';

class RegisterAvatarSection extends StatelessWidget {
  final File? imageFile;
  final bool isLoading;
  final VoidCallback onTap;

  const RegisterAvatarSection({
    super.key,
    required this.imageFile,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPhoto = imageFile != null;

    return Center(
      child: Column(
        children: [
          ProfilePictureWidget(
            imageFile: imageFile,
            size: 100,
            showAddBadge: !hasPhoto,
            isLoading: isLoading,
            onTap: onTap,
          ),
          const SizedBox(height: 8),
          Text(
            hasPhoto
                ? 'Fotoğrafı Değiştir'
                : 'Profil Fotoğrafı Ekle (İsteğe Bağlı)',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
