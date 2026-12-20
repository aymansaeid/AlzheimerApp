import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar_circle.dart';

class PatientDashboardHeader extends StatelessWidget {
  final String patientName;
  final String? profilePhotoUrl;

  const PatientDashboardHeader({
    super.key,
    required this.patientName,
    this.profilePhotoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.xl,
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_getGreeting(), style: theme.textTheme.bodyMedium),
                      Text(
                        patientName,
                        style: theme.textTheme.headlineLarge,
                      ),
                    ],
                  ),
                ),
                AvatarCircle(
                  initials: _getInitials(patientName),
                  size: AppSizes.avatarXl,
                  imageUrl: profilePhotoUrl,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.55,
                ),
                borderRadius: AppRadius.md,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      _getDateString(),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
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

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Günaydın,';
    } else if (hour < 18) {
      return 'Tünaydın,';
    } else {
      return 'İyi akşamlar,';
    }
  }

  String _getDateString() {
    final now = DateTime.now();
    try {
      initializeDateFormatting('tr_TR', null);
      final formatter = DateFormat('EEEE, d MMMM yyyy', 'tr_TR');
      return formatter.format(now);
    } catch (_) {
      final formatter = DateFormat('EEEE, d MMMM yyyy');
      return formatter.format(now);
    }
  }
}
