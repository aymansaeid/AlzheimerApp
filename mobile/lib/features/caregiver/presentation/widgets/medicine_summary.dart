import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../medication/domain/entities/medicine.dart';
import '../../../medication/presentation/bloc/medicine_bloc.dart';
import '../../../medication/presentation/pages/medicine_detail_screen.dart';
import '../bloc/dashboard_bloc.dart';

class MedicineSummary extends StatelessWidget {
  final List<Medicine> medicines;

  const MedicineSummary({super.key, required this.medicines});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (medicines.isEmpty) {
      return Card(
        elevation: 0,
        shape: AppCardStyles.surfaceShape(context, borderRadius: AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
          child: Center(
            child: Column(
              children: [
                Icon(
                  Icons.medication_outlined,
                  size: 48,
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.4,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Bugün için planlanmış ilaç bulunmuyor.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: medicines.length,
      itemBuilder: (context, index) {
        final med = medicines[index];
        final hasVariedDosages = med.hasVariedDosages;
        final formattedTimes = med.effectiveScheduleTimes
            .map((t) => t.length >= 5 ? t.substring(0, 5) : t)
            .join(', ');
        final hasInstructions =
            med.instructions != null && med.instructions!.trim().isNotEmpty;
        final dosageText = med.dosageSummary;
        final subtitle = hasInstructions
            ? '$dosageText • ${med.instructions!.trim()}'
            : dosageText;

        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          shape: AppCardStyles.surfaceShape(context, borderRadius: AppRadius.lg),
          child: InkWell(
            onTap: () {
              final medicineBloc = context.read<MedicineBloc>();
              final dashboardState = context.read<DashboardBloc>().state;
              final isPrimaryAdmin =
                  dashboardState is DashboardLoaded &&
                  dashboardState.isCurrentPatientAdmin;
              context.pushNamed(
                'caregiver_medication_detail',
                pathParameters: {'id': med.id},
                queryParameters: {
                  'patientId': med.patientId,
                  'date': DateTime.now().toIso8601String(),
                  'isPrimaryAdmin': isPrimaryAdmin.toString(),
                },
                extra: MedicineDetailRouteArgs(bloc: medicineBloc),
              );
            },
            borderRadius: AppRadius.lg,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.medication,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          med.name,
                          style: AppTextStyles.cardTitle(context),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (!hasVariedDosages) ...[
                        Text(
                          formattedTimes,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            med.isActive
                                ? Icons.check_circle_rounded
                                : Icons.pause_circle_rounded,
                            color: med.isActive
                                ? theme.appColors.success
                                : theme.colorScheme.onSurfaceVariant,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            med.isActive ? 'Aktif' : 'Durduruldu',
                            style: AppTextStyles.compactBadge(
                              context,
                              color: med.isActive
                                  ? theme.appColors.success
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
