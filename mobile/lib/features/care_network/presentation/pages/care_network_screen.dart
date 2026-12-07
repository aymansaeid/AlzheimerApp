import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/widgets/app_error_view.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/care_network_bloc.dart';
import '../bloc/care_network_event.dart';
import '../bloc/care_network_state.dart';
import '../widgets/care_network_list_view.dart';
import '../widgets/invite_family_dialog.dart';
import '../widgets/join_patient_dialog.dart';
import '../widgets/leave_team_confirm_dialog.dart';
import '../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_bloc.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_event.dart';
import 'package:mobile/features/care_network/domain/entities/care_team_member.dart';
import 'package:mobile/features/caregiver/domain/entities/followed_patient.dart';
import 'package:mobile/features/memory_content/features/feed/presentation/bloc/memory_bloc.dart';

class CareNetworkScreen extends StatelessWidget {
  const CareNetworkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    final String? currentUserId = authState is AuthAuthenticated
        ? authState.user.id
        : null;

    final dashboardState = context.read<DashboardBloc>().state;
    List<FollowedPatient> patients = [];
    if (dashboardState is DashboardLoaded) {
      patients = dashboardState.patients;
    } else if (dashboardState is DashboardLoading) {
      patients = dashboardState.patients ?? [];
    } else if (dashboardState is DashboardError) {
      patients = dashboardState.patients ?? [];
    }

    final careNetworkBloc = context.read<CareNetworkBloc>();
    if (careNetworkBloc.state is CareNetworkInitial && patients.isNotEmpty) {
      careNetworkBloc.add(
        FetchCareNetwork(currentUserId ?? '', patients: patients),
      );
    }

    return BlocListener<DashboardBloc, DashboardState>(
      listener: (context, dashState) {
        if (dashState is DashboardLoaded) {
          final cnBloc = context.read<CareNetworkBloc>();
          final cnState = cnBloc.state;
          if (cnState is CareNetworkInitial) {
            cnBloc.add(
              FetchCareNetwork(
                currentUserId ?? '',
                patients: dashState.patients,
              ),
            );
          } else if (cnState is CareNetworkLoaded) {
            final currentIds = cnState.patients.map((p) => p.patientId).toSet();
            final newIds = dashState.patients.map((p) => p.patientId).toSet();
            final idsChanged =
                currentIds.length != newIds.length ||
                !currentIds.containsAll(newIds);
            final adminChanged = dashState.patients.any((np) {
              final existing = cnState.patients
                  .cast<FollowedPatient?>()
                  .firstWhere(
                    (ep) => ep?.patientId == np.patientId,
                    orElse: () => null,
                  );
              return existing == null ||
                  existing.isPrimaryAdmin != np.isPrimaryAdmin;
            });
            if (idsChanged || adminChanged) {
              cnBloc.add(
                FetchCareNetwork(
                  currentUserId ?? '',
                  patients: dashState.patients,
                ),
              );
            }
          }
        }
      },
      child: const CareNetworkView(),
    );
  }
}

class CareNetworkView extends StatelessWidget {
  const CareNetworkView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = context.read<AuthBloc>().state;
    final String? currentUserId = authState is AuthAuthenticated
        ? authState.user.id
        : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bağlantılar Ağı'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_link),
            tooltip: 'Yeni Hastaya Bağlan',
            onPressed: () {
              final bloc = context.read<CareNetworkBloc>();
              JoinPatientDialog.show(
                context,
                onJoin: (inviteCode, relationship) {
                  bloc.add(
                    AcceptInviteClicked(
                      inviteCode: inviteCode,
                      relationship: relationship,
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
      body: BlocListener<CareNetworkBloc, CareNetworkState>(
        listener: (context, state) {
          if (state is CareNetworkLoaded) {
            final dashboardBloc = context.read<DashboardBloc>();
            final dashboardState = dashboardBloc.state;
            if (dashboardState is DashboardLoaded) {
              for (final entry in state.isAdminForPatient.entries) {
                final existing = dashboardState.patients
                    .cast<FollowedPatient?>()
                    .firstWhere(
                      (p) => p?.patientId == entry.key,
                      orElse: () => null,
                    );
                if (existing != null &&
                    existing.isPrimaryAdmin != entry.value) {
                  dashboardBloc.add(
                    UpdateLocalPatientAdminStatus(
                      patientId: entry.key,
                      isPrimaryAdmin: entry.value,
                    ),
                  );
                }
              }
            }
          } else if (state is CareNetworkActionSuccess) {
            AppSnackBar.showSuccess(context, state.message);
          } else if (state is CareNetworkJoinSuccess) {
            AppSnackBar.showSuccess(
              context,
              'Yeni hastaya başarıyla bağlandınız.',
            );
          } else if (state is CareNetworkEmpty) {
            context.read<DashboardBloc>().add(ResetDashboard());
            context.read<MedicineBloc>().add(ResetMedications());
            context.goNamed('caregiver_setup');
          } else if (state is CareNetworkError) {
            AppSnackBar.showError(context, state.message);
          }
        },
        child: BlocBuilder<CareNetworkBloc, CareNetworkState>(
          builder: (context, state) {
            if (state is CareNetworkLoading || state is CareNetworkInitial) {
              return const Center(child: CircularProgressIndicator());
            } else if (state is CareNetworkError) {
              if (state.patients != null && state.patients!.isNotEmpty) {
                return _buildNetworkList(
                  context: context,
                  patients: state.patients!,
                  patientTeams: state.patientTeams ?? {},
                  isAdminForPatient: state.isAdminForPatient ?? {},
                  currentUserId: currentUserId,
                );
              }
              return AppErrorView(
                message: state.message,
                onRetry: () {
                  final dbState = context.read<DashboardBloc>().state;
                  List<FollowedPatient> dbPatients = [];
                  if (dbState is DashboardLoaded) {
                    dbPatients = dbState.patients;
                  } else if (dbState is DashboardLoading) {
                    dbPatients = dbState.patients ?? [];
                  } else if (dbState is DashboardError) {
                    dbPatients = dbState.patients ?? [];
                  }
                  context.read<CareNetworkBloc>().add(
                    FetchCareNetwork(
                      currentUserId ?? '',
                      patients: dbPatients,
                    ),
                  );
                },
              );
            } else if (state is CareNetworkLoaded) {
              if (state.patients.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      'Takip ettiğiniz herhangi bir hasta bulunmamaktadır.',
                      style: theme.textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return _buildNetworkList(
                context: context,
                patients: state.patients,
                patientTeams: state.patientTeams,
                isAdminForPatient: state.isAdminForPatient,
                currentUserId: currentUserId,
              );
            }
            return const SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildNetworkList({
    required BuildContext context,
    required List<FollowedPatient> patients,
    required Map<String, List<CareTeamMember>> patientTeams,
    required Map<String, bool> isAdminForPatient,
    required String? currentUserId,
  }) {
    final bloc = context.read<CareNetworkBloc>();

    return CareNetworkListView(
      patients: patients,
      patientTeams: patientTeams,
      isAdminForPatient: isAdminForPatient,
      currentUserId: currentUserId,
      onRefresh: () async {
        bloc.add(FetchCareNetwork(currentUserId ?? '', patients: patients));
      },
      onInvitePressed: (patientId) {
        InviteFamilyDialog.show(context, patientId: patientId, bloc: bloc);
      },
      onLeavePressed: (patientId, patientName) {
        LeaveTeamConfirmDialog.show(
          context,
          patientName: patientName,
          onConfirm: () => bloc.add(LeaveTeamClicked(patientId)),
        );
      },
      onMemberTapped: (patientId, member) {
        context.pushNamed(
          'user_detail',
          pathParameters: {'id': member.id},
          queryParameters: {'patientId': patientId},
          extra: {
            'bloc': bloc,
            'user': member,
            'memoryBloc': context.read<MemoryBloc>(),
          },
        );
      },
    );
  }
}
