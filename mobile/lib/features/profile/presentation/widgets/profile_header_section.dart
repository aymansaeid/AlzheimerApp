import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'profile_avatar_section.dart';

class ProfileHeaderSection extends StatelessWidget {
  final User user;
  final bool isAvatarLoading;

  const ProfileHeaderSection({
    super.key,
    required this.user,
    required this.isAvatarLoading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPatient = user.role == 'patient';

    return Column(
      children: [
        const SizedBox(height: 24),
        ProfileAvatarSection(user: user, isLoading: isAvatarLoading),
        const SizedBox(height: 16),
        Text(
          textAlign: TextAlign.center,
          user.fullName,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          user.email,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: isPatient
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.secondaryContainer,
            borderRadius: AppRadius.xl,
          ),
          child: Text(
            isPatient ? 'Hasta' : 'Takipçi',
            style: theme.textTheme.labelLarge?.copyWith(
              color: isPatient
                  ? theme.colorScheme.onPrimaryContainer
                  : theme.colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
