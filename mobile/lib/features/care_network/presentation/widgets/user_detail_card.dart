import 'package:material_ui/material_ui.dart';
import '../../../../core/widgets/avatar_circle.dart';
import '../../../../core/widgets/image_preview_dialog.dart';
import '../../domain/entities/care_team_member.dart';

class UserDetailCard extends StatelessWidget {
  final CareTeamMember user;
  final bool isMe;
  final bool isPatientView;

  const UserDetailCard({
    super.key,
    required this.user,
    required this.isMe,
    this.isPatientView = false,
  });

  String _getInitials(String fullName) {
    if (fullName.trim().isEmpty) return '?';
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photoUrl = user.profilePhotoUrl?.trim() ?? '';
    final hasPhoto = photoUrl.isNotEmpty;

    final avatar = AvatarCircle(
      initials: _getInitials(user.fullName),
      size: 136,
      imageUrl: user.profilePhotoUrl,
      backgroundColor: theme.colorScheme.surfaceContainerHighest,
      textStyle: theme.textTheme.displayLarge?.copyWith(
        fontSize: 44,
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.primary,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 32),
        if (hasPhoto)
          Semantics(
            button: true,
            label: 'Profil fotoğrafını büyüt',
            child: GestureDetector(
              onTap: () => ImagePreviewDialog.show(
                context,
                imageSource: photoUrl,
                isLocalFile: false,
              ),
              child: avatar,
            ),
          )
        else
          avatar,
        const SizedBox(height: 24),
        Text(
          user.fullName,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        if (!isPatientView) ...[
          const SizedBox(height: 8),
          Text(
            user.role == 'Admin' ? 'Yönetici (Admin)' : 'Takipçi (Viewer)',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
        if (user.relationshipType != null &&
            user.relationshipType!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer.withValues(
                alpha: 0.3,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "Yakınlık Derecesi: ${user.relationshipType}",
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
        if (!isPatientView &&
            user.phoneNumber != null &&
            user.phoneNumber!.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            "Telefon: ${user.phoneNumber}",
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (!isPatientView && user.email != null && user.email!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            "E-posta: ${user.email}",
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (!isPatientView && isMe)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Bu sizin profiliniz',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
