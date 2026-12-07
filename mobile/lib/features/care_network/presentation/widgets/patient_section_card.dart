import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar_circle.dart';
import '../../domain/entities/care_team_member.dart';
import '../../../caregiver/domain/entities/followed_patient.dart';
import 'team_member_list_item.dart';

class PatientSectionCard extends StatelessWidget {
  final FollowedPatient patient;
  final List<CareTeamMember> team;
  final bool isAdmin;
  final String? currentUserId;
  final VoidCallback onInvitePressed;
  final VoidCallback onLeavePressed;
  final Function(CareTeamMember) onMemberTapped;

  const PatientSectionCard({
    super.key,
    required this.patient,
    required this.team,
    required this.isAdmin,
    this.currentUserId,
    required this.onInvitePressed,
    required this.onLeavePressed,
    required this.onMemberTapped,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: AppSpacing.xxl),
      shape: AppCardStyles.surfaceShape(context),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarCircle(
                  initials: patient.fullName.isNotEmpty
                      ? patient.fullName[0].toUpperCase()
                      : 'H',
                  size: AppSizes.avatarLg,
                  imageUrl: patient.profilePhotoUrl,
                  backgroundColor: colorScheme.primaryContainer,
                  textStyle: AppTextStyles.cardTitle(
                    context,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.fullName,
                        style: AppTextStyles.cardTitle(context),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Text(
                            'Hasta',
                            style: AppTextStyles.cardSubtitle(context),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer.withValues(
                                alpha: 0.65,
                              ),
                              borderRadius: AppRadius.full,
                            ),
                            child: Text(
                              '${team.length} üye',
                              style: AppTextStyles.badgeLabel(
                                context,
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isAdmin)
                  IconButton.filledTonal(
                    onPressed: onInvitePressed,
                    icon: const Icon(Icons.person_add),
                    tooltip: 'Aile Üyesi Davet Et',
                  ),
              ],
            ),
            const Divider(height: AppSpacing.xxl),
            if (team.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text(
                  'Bu hastanın henüz takip ekibi bulunmuyor.',
                  style: AppTextStyles.cardSubtitle(context),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: team.length,
                itemBuilder: (context, teamIndex) {
                  final member = team[teamIndex];
                  final isMe = member.id == currentUserId;
                  return TeamMemberListItem(
                    member: member,
                    isMe: isMe,
                    isCurrentUserAdmin: isAdmin,
                    onTap:
                        (member.role.toLowerCase() == 'patient' ||
                            member.id.isEmpty)
                        ? null
                        : () => onMemberTapped(member),
                  );
                },
              ),
            if (!isAdmin) ...[
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: AppButtonStyles.destructiveOutlined(context),
                  onPressed: onLeavePressed,
                  icon: const Icon(Icons.exit_to_app),
                  label: const Text('Takımdan Ayrıl'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
