import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/phone_launcher.dart';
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
    final colorScheme = theme.colorScheme;
    final photoUrl = user.profilePhotoUrl?.trim() ?? '';
    final hasPhoto = photoUrl.isNotEmpty;
    final isAdmin = user.role.toLowerCase() == 'admin';
    final roleLabel = isAdmin ? 'Yönetici' : 'Takipçi';
    final hasRelationship =
        user.relationshipType != null &&
        user.relationshipType!.trim().isNotEmpty;
    final hasPhone = PhoneLauncher.hasCallablePhone(user.phoneNumber);
    final hasEmail = user.email != null && user.email!.trim().isNotEmpty;

    final avatar = AvatarCircle(
      initials: _getInitials(user.fullName),
      size: AppSizes.avatarHero,
      imageUrl: user.profilePhotoUrl,
      backgroundColor: colorScheme.surfaceContainerHighest,
      textStyle: theme.textTheme.displayMedium?.copyWith(
        color: colorScheme.primary,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: AppSpacing.xxxl),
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
        const SizedBox(height: AppSpacing.xxl),
        Text(
          user.fullName,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            if (!isPatientView)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: isAdmin
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: AppRadius.full,
                ),
                child: Text(
                  roleLabel,
                  style: AppTextStyles.badgeLabel(
                    context,
                    color: isAdmin
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (hasRelationship)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: AppRadius.full,
                ),
                child: Text(
                  user.relationshipType!.trim(),
                  style: AppTextStyles.badgeLabel(
                    context,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            if (!isPatientView && isMe)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: AppRadius.full,
                ),
                child: Text(
                  'Bu sizin profiliniz',
                  style: AppTextStyles.badgeLabel(
                    context,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
          ],
        ),
        if (!isMe && hasPhone) ...[
          const SizedBox(height: AppSpacing.xl),
          ElevatedButton.icon(
            style: AppButtonStyles.callActionElevated(context),
            onPressed: () {
              if (isPatientView) {
                PhoneLauncher.confirmAndCallPhone(
                  context,
                  personName: user.fullName,
                  relationship: user.relationshipType,
                  rawPhone: user.phoneNumber,
                );
              } else {
                PhoneLauncher.callPhone(context, user.phoneNumber);
              }
            },
            icon: const Icon(Icons.phone_rounded),
            label: const Text('Ara'),
          ),
        ],
        if (hasPhone || (!isPatientView && hasEmail)) ...[
          const SizedBox(height: AppSpacing.xl),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: AppCardStyles.surfaceShape(context),
            child: Column(
              children: [
                if (hasPhone)
                  ListTile(
                    leading: Icon(
                      Icons.phone_android_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      'Telefon',
                      style: AppTextStyles.metaCaption(context),
                    ),
                    subtitle: SelectableText(
                      user.phoneNumber!.trim(),
                      style: AppTextStyles.cardTitle(context),
                    ),
                  ),
                if (hasPhone && !isPatientView && hasEmail)
                  const Divider(height: 1, indent: 56),
                if (!isPatientView && hasEmail)
                  ListTile(
                    leading: Icon(
                      Icons.email_outlined,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      'E-posta',
                      style: AppTextStyles.metaCaption(context),
                    ),
                    subtitle: Text(
                      user.email!.trim(),
                      style: AppTextStyles.cardTitle(context),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
