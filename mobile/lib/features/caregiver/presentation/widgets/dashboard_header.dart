import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

class DashboardHeader extends StatelessWidget {
  final int unreadAlertCount;
  final VoidCallback onNotificationsTap;

  const DashboardHeader({
    super.key,
    required this.unreadAlertCount,
    required this.onNotificationsTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _greetingSection(theme)),
        const SizedBox(width: AppSpacing.lg),
        _notificationButton(context, theme),
      ],
    );
  }

  Widget _greetingSection(ThemeData theme) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        String caregiverName = 'Bakıcı';
        if (authState is AuthAuthenticated) {
          caregiverName = authState.user.fullName;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Merhaba,', style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$caregiverName 👋',
              style: theme.textTheme.headlineMedium,
            ),
          ],
        );
      },
    );
  }

  Widget _notificationButton(BuildContext context, ThemeData theme) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: AppRadius.md,
        onTap: onNotificationsTap,
        child: Stack(
          children: [
            _notificationIconBox(theme),
            if (unreadAlertCount > 0) _alertBadge(context, theme),
          ],
        ),
      ),
    );
  }

  Widget _notificationIconBox(ThemeData theme) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: AppRadius.md,
      ),
      child: Icon(
        Icons.notifications_outlined,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }

  Widget _alertBadge(BuildContext context, ThemeData theme) {
    return Positioned(
      top: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          shape: BoxShape.circle,
        ),
        child: Text(
          '$unreadAlertCount',
          style: AppTextStyles.microBadge(
            context,
            color: theme.colorScheme.onError,
          ),
        ),
      ),
    );
  }
}
