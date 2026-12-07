import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class DashboardNoPatientsCard extends StatelessWidget {
  final VoidCallback onAddPatientTap;

  const DashboardNoPatientsCard({
    super.key,
    required this.onAddPatientTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: AppCardStyles.surfaceShape(context, borderRadius: AppRadius.xxl),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _iconBadge(theme),
              const SizedBox(height: 20),
              _titleText(theme),
              const SizedBox(height: 12),
              _descriptionText(theme),
              const SizedBox(height: 24),
              _addPatientButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBadge(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.supervised_user_circle_rounded,
        size: 56,
        color: theme.colorScheme.primary,
      ),
    );
  }

  Widget _titleText(ThemeData theme) {
    return Text(
      'Takip Edilen Hasta Bulunmuyor',
      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      textAlign: TextAlign.center,
    );
  }

  Widget _descriptionText(ThemeData theme) {
    return Text(
      'Hastanızın güvenlik durumunu ve bugünkü ilaç uyumunu takip edebilmek için lütfen önce takip ettiğiniz hastalar arasına ekleme yapın.',
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.4,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _addPatientButton(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onAddPatientTap,
      style: AppButtonStyles.mediumElevated(context),
      icon: const Icon(Icons.person_add_rounded),
      label: const Text('Hasta İlişkisi Ekle'),
    );
  }
}
