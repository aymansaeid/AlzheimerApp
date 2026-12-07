import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar_circle.dart';
import '../../domain/entities/care_team_member.dart';

class TeamMemberListItem extends StatelessWidget {
  final CareTeamMember member;
  final bool isMe;
  final bool isCurrentUserAdmin;
  final VoidCallback? onTap;

  const TeamMemberListItem({
    super.key,
    required this.member,
    required this.isMe,
    required this.isCurrentUserAdmin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final formattedDate = DateFormat('dd.MM.yyyy').format(member.joinedAt);
    final isAdmin = member.role.toLowerCase() == 'admin';
    final roleLabel = isAdmin ? 'Yönetici' : 'Takipçi';
    final hasRelationship =
        member.relationshipType != null &&
        member.relationshipType!.trim().isNotEmpty;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: AppCardStyles.surfaceShape(context, borderRadius: AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lg,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              AvatarCircle(
                initials: member.fullName.isNotEmpty
                    ? member.fullName[0].toUpperCase()
                    : 'Ü',
                size: AppSizes.avatarMd,
                imageUrl: member.profilePhotoUrl,
                backgroundColor: isAdmin
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerHighest,
                textStyle: AppTextStyles.cardTitle(
                  context,
                  color: isAdmin
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            member.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cardTitle(context),
                          ),
                        ),
                        if (isMe)
                          Container(
                            margin: const EdgeInsets.only(left: AppSpacing.sm),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: AppRadius.full,
                            ),
                            child: Text(
                              'Ben',
                              style: AppTextStyles.badgeLabel(
                                context,
                                color: colorScheme.onPrimary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isAdmin
                                ? colorScheme.primary.withValues(alpha: 0.12)
                                : colorScheme.surfaceContainerHighest,
                            borderRadius: AppRadius.full,
                          ),
                          child: Text(
                            roleLabel,
                            style: AppTextStyles.badgeLabel(
                              context,
                              color: isAdmin
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (hasRelationship)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer.withValues(
                                alpha: 0.65,
                              ),
                              borderRadius: AppRadius.full,
                            ),
                            child: Text(
                              member.relationshipType!.trim(),
                              style: AppTextStyles.badgeLabel(
                                context,
                                color: colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                        Text(
                          'Katılım: $formattedDate',
                          style: AppTextStyles.metaCaption(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
