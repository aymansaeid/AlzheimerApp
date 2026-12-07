import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/widgets/profile_picture_widget.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'profile_avatar_handler.dart';

class ProfileAvatarSection extends StatelessWidget {
  final User user;
  final bool isLoading;

  const ProfileAvatarSection({
    super.key,
    required this.user,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        user.profilePhotoUrl != null && user.profilePhotoUrl!.isNotEmpty;

    return Center(
      child: ProfilePictureWidget(
        imageUrl: user.profilePhotoUrl,
        initials: _getInitials(user.fullName),
        size: 110,
        showAddBadge: !hasPhoto,
        isLoading: isLoading,
        onTap: () => handleProfileAvatarTap(
          context,
          userId: user.id,
          currentProfilePhotoUrl: user.profilePhotoUrl,
        ),
      ),
    );
  }

  String _getInitials(String fullName) {
    if (fullName.trim().isEmpty) return '?';
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }
}
