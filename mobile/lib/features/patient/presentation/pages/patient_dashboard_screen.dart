import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import '../../../../core/di/injection.dart';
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
                          const SizedBox(height: 20),
                          const SectionTitle(text: 'Bugünkü İlaçlar'),
                          if (sortedMedicines.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 20.0,
                              ),
                              child: Center(
                                child: Text(
                                  dashboard.todayMedicines.isNotEmpty
                                      ? 'Bugünkü tüm ilaçlarınızı aldınız.'
                                      : 'Bugün için planlanmış ilaç yok.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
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
                                padding: const EdgeInsets.only(bottom: 8),
                                child: PatientMedicationCard(
                                  name: m.medicineName,
                                  time: timeStr,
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

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_getGreeting(), style: theme.textTheme.bodyMedium),
              Text(patientName, style: theme.textTheme.headlineLarge),
              const SizedBox(height: 4),
              Text(_getDateString(), style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        AvatarCircle(
          initials: getInitials(patientName),
          size: 72,
          imageUrl: profilePhotoUrl,
        ),
      ],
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
