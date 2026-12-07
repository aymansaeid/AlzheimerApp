import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/avatar_circle.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../care_network/domain/entities/care_team_member.dart';
import '../../../medication/domain/usecases/get_medicines_usecase.dart';
import '../../../medication/presentation/bloc/medicine_bloc.dart';
import '../../../medication/presentation/bloc/medicine_event.dart';
import '../../../medication/presentation/bloc/medicine_state.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_bloc.dart';
import '../bloc/patient_dashboard_bloc.dart';
import '../widgets/loved_ones_grid.dart';
import '../widgets/patient_medication_card.dart';
import '../widgets/slide_to_sos_button.dart';

class PatientDashboardScreen extends StatelessWidget {
  const PatientDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          getIt<PatientDashboardBloc>()..add(const LoadPatientDashboardEvent()),
      child: const PatientDashboardView(),
    );
  }
}

class PatientDashboardView extends StatelessWidget {
  const PatientDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: BlocConsumer<PatientDashboardBloc, PatientDashboardState>(
        listenWhen: (previous, current) {
          if (current is! PatientDashboardLoaded) return false;
          if (previous is! PatientDashboardLoaded) {
            return current.sosFeedbackId > 0;
          }
          return previous.sosFeedbackId != current.sosFeedbackId;
        },
        listener: (context, state) {
          if (state is PatientDashboardLoaded &&
              state.sosFeedbackMessage != null &&
              state.sosFeedbackMessage!.isNotEmpty) {
            if (state.sosIsError) {
              AppSnackBar.showError(context, state.sosFeedbackMessage!);
            } else {
              AppSnackBar.showSuccess(context, state.sosFeedbackMessage!);
            }
          }
        },
        builder: (context, state) {
          if (state is PatientDashboardLoading ||
              state is PatientDashboardInitial) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is PatientDashboardError) {
            return AppErrorView(
              message: state.message,
              onRetry: () {
                context.read<PatientDashboardBloc>().add(
                  const LoadPatientDashboardEvent(),
                );
              },
            );
          } else if (state is PatientDashboardLoaded) {
            final dashboard = state.dashboardData;

            // Only show un-taken medicines on the dashboard, sorted by local schedule time.
            final sortedMedicines =
                dashboard.todayMedicines.where((m) => m.status != 1).toList()
                  ..sort(
                    (a, b) => a.scheduledAt.toLocal().compareTo(
                      b.scheduledAt.toLocal(),
                    ),
                  );

            final totalCount = dashboard.todayMedicines.length;
            final takenCount =
                dashboard.todayMedicines.where((m) => m.status == 1).length;
            final now = DateTime.now();

            return RefreshIndicator(
              notificationPredicate: state.isSendingSos
                  ? (_) => false
                  : defaultScrollNotificationPredicate,
              onRefresh: () async {
                context.read<PatientDashboardBloc>().add(
                  const LoadPatientDashboardEvent(),
                );
                final authState = context.read<AuthBloc>().state;
                if (authState is AuthAuthenticated &&
                    authState.user.role == 'patient') {
                  unawaited(getIt<GetMedicinesUseCase>()(authState.user.id));
                }
              },
              child: Scaffold(
                body: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: state.isSendingSos
                          ? const NeverScrollableScrollPhysics()
                          : const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          _buildHeader(
                            theme,
                            dashboard.patientName,
                            dashboard.profilePhotoUrl,
                          ),
                          const SizedBox(height: 20),
                          _buildSOSButton(
                            context,
                            theme,
                            isSendingSos: state.isSendingSos,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          SectionTitle(
                            text: 'Bugünkü İlaçlar',
                            trailing: totalCount > 0
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (takenCount >= totalCount
                                              ? theme.appColors.success
                                              : theme.colorScheme.primary)
                                          .withValues(alpha: 0.12),
                                      borderRadius: AppRadius.full,
                                    ),
                                    child: Text(
                                      '$takenCount / $totalCount alındı',
                                      style: AppTextStyles.badgeLabel(
                                        context,
                                        color: takenCount >= totalCount
                                            ? theme.appColors.success
                                            : theme.colorScheme.primary,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          if (sortedMedicines.isEmpty)
                            Card(
                              elevation: 0,
                              margin: EdgeInsets.zero,
                              color: totalCount > 0
                                  ? theme.appColors.successContainer
                                  : theme.colorScheme.surfaceContainerLow,
                              shape: AppCardStyles.surfaceShape(
                                context,
                                borderColor: totalCount > 0
                                    ? theme.appColors.successBorder
                                    : null,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Row(
                                  children: [
                                    Icon(
                                      totalCount > 0
                                          ? Icons.check_circle_rounded
                                          : Icons.event_available_rounded,
                                      color: totalCount > 0
                                          ? theme.appColors.success
                                          : theme.colorScheme.onSurfaceVariant,
                                      size: 24,
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Text(
                                        totalCount > 0
                                            ? 'Bugünkü tüm ilaçlarınızı aldınız.'
                                            : 'Bugün için planlanmış ilaç yok.',
                                        style: AppTextStyles.cardTitle(
                                          context,
                                          color: totalCount > 0
                                              ? theme.appColors.onSuccessContainer
                                              : theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ...sortedMedicines.map((m) {
                              final scheduledLocal = m.scheduledAt.toLocal();
                              final isFuture = scheduledLocal.isAfter(now);
                              final timeStr = DateFormat(
                                'HH:mm',
                              ).format(scheduledLocal);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: PatientMedicationCard(
                                  name: m.medicineName,
                                  time: timeStr,
                                  dosage: m.dosage,
                                  instructions: m.instructions,
                                  isTaken: m.status == 1,
                                  isMissed: m.status == 2,
                                  isFuture: isFuture,
                                  onTap: state.isSendingSos
                                      ? null
                                      : () async {
                                          final medicineBloc = context
                                              .read<MedicineBloc>();
                                          if (medicineBloc.state
                                              is MedicineInitial) {
                                            final authState = context
                                                .read<AuthBloc>()
                                                .state;
                                            if (authState
                                                is AuthAuthenticated) {
                                              medicineBloc.add(
                                                LoadDailyMedicinesEvent(
                                                  authState.user.id,
                                                  DateTime.now(),
                                                  loadMedicinesList: true,
                                                ),
                                              );
                                            }
                                          }
                                          final result = await context
                                              .pushNamed<bool>(
                                                'patient_medication_detail',
                                                pathParameters: {'id': m.id},
                                                queryParameters: {
                                                  'date': DateTime.now()
                                                      .toIso8601String(),
                                                },
                                                extra: m,
                                              );
                                          if (result == true &&
                                              context.mounted) {
                                            context
                                                .read<PatientDashboardBloc>()
                                                .add(
                                                  const LoadPatientDashboardEvent(),
                                                );
                                          }
                                        },
                                  onMarkAsTaken: state.isSendingSos
                                      ? null
                                      : () {
                                          context
                                              .read<PatientDashboardBloc>()
                                              .add(
                                                DashboardMedicineTakenEvent(
                                                  m.id,
                                                  1,
                                                ),
                                              );
                                        },
                                ),
                              );
                            }),
                          const SizedBox(height: 20),
                          const SectionTitle(text: 'Sevdiklerin'),
                          if (dashboard.lovedOnes.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 20.0,
                              ),
                              child: Center(
                                child: Text(
                                  'Henüz eklenmiş bir yakınınız yok.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                          else
                            IgnorePointer(
                              ignoring: state.isSendingSos,
                              child: LovedOnesGrid(
                                lovedOnes: dashboard.lovedOnes,
                                constraints: constraints,
                                onCallLovedOne: (lovedOne) =>
                                    PhoneLauncher.confirmAndCallPhone(
                                      context,
                                      personName: lovedOne.fullName,
                                      relationship: lovedOne.relationshipType,
                                      rawPhone: lovedOne.phone,
                                    ),
                                onMemoryPersonTapped: (lovedOne) {
                                  if (state.isSendingSos) return;
                                  final authState = context
                                      .read<AuthBloc>()
                                      .state;
                                  final patientId =
                                      authState is AuthAuthenticated
                                      ? authState.user.id
                                      : '';
                                  final member = CareTeamMember(
                                    id: lovedOne.followerId,
                                    fullName: lovedOne.fullName,
                                    role: lovedOne.isPrimary
                                        ? 'Admin'
                                        : 'Viewer',
                                    joinedAt:
                                        DateTime.tryParse(lovedOne.joinedAt) ??
                                        DateTime.now(),
                                    phoneNumber: lovedOne.phone,
                                    profilePhotoUrl: lovedOne.profilePhotoUrl,
                                    relationshipType: lovedOne.relationshipType,
                                  );
                                  context.pushNamed(
                                    'user_detail',
                                    pathParameters: {'id': lovedOne.followerId},
                                    queryParameters: {
                                      if (patientId.isNotEmpty)
                                        'patientId': patientId,
                                    },
                                    extra: {
                                      'user': member,
                                      'isPatientView': true,
                                      'memoryBloc': context.read<MemoryBloc>(),
                                    },
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            );
          }
          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildHeader(
    ThemeData theme,
    String patientName,
    String? profilePhotoUrl,
  ) {
    String getInitials(String fullName) {
      if (fullName.trim().isEmpty) return '?';
      final parts = fullName.trim().split(RegExp(r'\s+'));
      if (parts.length > 1) {
        return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
      }
      return parts[0][0].toUpperCase();
    }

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
                  initials: getInitials(patientName),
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

  Widget _buildSOSButton(
    BuildContext context,
    ThemeData theme, {
    required bool isSendingSos,
  }) {
    return SlideToSosButton(
      isSendingSos: isSendingSos,
      onTriggered: () {
        context.read<PatientDashboardBloc>().add(
          const TriggerEmergencySosEvent(),
        );
      },
    );
  }
}
