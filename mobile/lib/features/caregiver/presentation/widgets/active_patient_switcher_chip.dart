import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar_circle.dart';
import '../../domain/entities/followed_patient.dart';
import '../bloc/dashboard_bloc.dart';

class ActivePatientSwitcherChip extends StatelessWidget {
  const ActivePatientSwitcherChip({super.key});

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
    DashboardBloc? dashboardBloc;
    try {
      dashboardBloc = context.read<DashboardBloc>();
    } catch (_) {
      return const SizedBox.shrink();
    }

    return BlocBuilder<DashboardBloc, DashboardState>(
      bloc: dashboardBloc,
      builder: (context, state) {
        List<FollowedPatient> patients = const [];
        String? activePatientId;

        if (state is DashboardLoaded) {
          patients = state.patients;
          activePatientId = state.summary.patientId;
        } else if (state is DashboardLoading) {
          patients = state.patients ?? const [];
          activePatientId =
              state.loadingPatientId ?? state.previousSummary?.patientId;
        }

        if (patients.length < 2) {
          return const SizedBox.shrink();
        }

        FollowedPatient activePatient = patients.first;
        for (final p in patients) {
          if (p.patientId == activePatientId) {
            activePatient = p;
            break;
          }
        }

        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;

        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Material(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.full,
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _showPatientSheet(
                context,
                dashboardBloc!,
                patients,
                activePatient.patientId,
              ),
              borderRadius: AppRadius.full,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AvatarCircle(
                      initials: _getInitials(activePatient.fullName),
                      size: 24,
                      imageUrl: activePatient.profilePhotoUrl,
                      backgroundColor: colorScheme.primary.withValues(
                        alpha: 0.14,
                      ),
                      textStyle: AppTextStyles.microBadge(
                        context,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 104),
                      child: Text(
                        activePatient.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPatientSheet(
    BuildContext context,
    DashboardBloc dashboardBloc,
    List<FollowedPatient> patients,
    String activePatientId,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colorScheme = theme.colorScheme;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: AppRadius.full,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Hasta Seçin',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ...patients.map((patient) {
                final isSelected = patient.patientId == activePatientId;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.lg,
                  ),
                  selected: isSelected,
                  selectedTileColor: colorScheme.primaryContainer.withValues(
                    alpha: 0.4,
                  ),
                  leading: AvatarCircle(
                    initials: _getInitials(patient.fullName),
                    size: 40,
                    imageUrl: patient.profilePhotoUrl,
                    backgroundColor: colorScheme.primary.withValues(
                      alpha: 0.12,
                    ),
                    textStyle: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    patient.fullName,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    if (!isSelected) {
                      dashboardBloc.add(SelectPatient(patient.patientId));
                    }
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
