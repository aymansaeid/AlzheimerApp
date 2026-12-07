import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/widgets/app_error_view.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/care_network_bloc.dart';
import '../bloc/care_network_event.dart';
import '../bloc/care_network_state.dart';
import '../widgets/patient_section_card.dart';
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
            onPressed: () => _showJoinPatientDialog(
              context,
              context.read<CareNetworkBloc>(),
            ),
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
                  theme: theme,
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
                theme: theme,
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
    required ThemeData theme,
    required List<FollowedPatient> patients,
    required Map<String, List<CareTeamMember>> patientTeams,
    required Map<String, bool> isAdminForPatient,
    required String? currentUserId,
  }) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<CareNetworkBloc>().add(
          FetchCareNetwork(currentUserId ?? '', patients: patients),
        );
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: patients.length,
        itemBuilder: (context, index) {
          final patient = patients[index];
          final team = patientTeams[patient.patientId] ?? [];
          final isAdmin = isAdminForPatient[patient.patientId] ?? false;

          return PatientSectionCard(
            patient: patient,
            team: team,
            isAdmin: isAdmin,
            currentUserId: currentUserId,
            onInvitePressed: () => _showInviteDialog(
              context,
              patient.patientId,
              context.read<CareNetworkBloc>(),
            ),
            onLeavePressed: () => _showLeaveConfirmDialog(
              context,
              patient.patientId,
              patient.fullName,
            ),
            onMemberTapped: (member) {
              final bloc = context.read<CareNetworkBloc>();
              context.pushNamed(
                'user_detail',
                pathParameters: {'id': member.id},
                queryParameters: {'patientId': patient.patientId},
                extra: {
                  'bloc': bloc,
                  'user': member,
                  'memoryBloc': context.read<MemoryBloc>(),
                },
              );
            },
          );
        },
      ),
    );
  }

  void _showInviteDialog(
    BuildContext context,
    String patientId,
    CareNetworkBloc bloc,
  ) {
    bloc.add(ClearGeneratedInvite());
    bloc.add(GenerateInviteClicked(patientId));

    showDialog(
      context: context,
      builder: (dialogContext) {
        return BlocProvider.value(
          value: bloc,
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.xxl,
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: BlocBuilder<CareNetworkBloc, CareNetworkState>(
                builder: (context, state) {
                  if (state is CareNetworkLoaded) {
                    if (state.isGeneratingCode) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          const Text(
                            'Davet kodu oluşturuluyor...',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      );
                    } else if (state.generatedCode != null) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Aile Üyesi Daveti',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Bu 6 haneli davet kodunu kopyalayıp davet etmek istediğiniz aile üyesiyle paylaşın.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer
                                  .withValues(alpha: 0.2),
                              borderRadius: AppRadius.md,
                              border: Border.all(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                state.generatedCode!,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 4,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: AppButtonStyles.mediumOutlined(
                                    context,
                                    borderRadius: AppRadius.lg,
                                  ),
                                  onPressed: () => Navigator.pop(context),
                                  child: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Kapat',
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: AppButtonStyles.mediumElevated(
                                    context,
                                    borderRadius: AppRadius.lg,
                                  ),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: state.generatedCode!),
                                    );
                                    AppSnackBar.showInfo(
                                      context,
                                      'Davet kodu kopyalandı!',
                                    );
                                  },
                                  icon: const Icon(Icons.copy, size: 18),
                                  label: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Kopyala',
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    }
                  } else if (state is CareNetworkError) {
                    return AppErrorView(
                      message: state.message,
                      padding: EdgeInsets.zero,
                      onRetry: () => Navigator.pop(context),
                      retryLabel: 'Kapat',
                    );
                  }

                  return const SizedBox(
                    height: 100,
                    child: Center(child: CircularProgressIndicator()),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  void _showLeaveConfirmDialog(
    BuildContext context,
    String patientId,
    String patientName,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Takımdan Ayrıl'),
          content: Text(
            '$patientName adlı hastanın takip ekibinden ayrılmak istediğinize emin misiniz?',
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: AppButtonStyles.mediumOutlined(
                      context,
                      borderRadius: AppRadius.lg,
                    ),
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('İptal', maxLines: 1, softWrap: false),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: AppButtonStyles.mediumElevated(
                      context,
                      backgroundColor: Theme.of(context).colorScheme.error,
                      foregroundColor: Theme.of(context).colorScheme.onError,
                      borderRadius: AppRadius.lg,
                    ),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      context.read<CareNetworkBloc>().add(
                        LeaveTeamClicked(patientId),
                      );
                    },
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Evet, Ayrıl', maxLines: 1, softWrap: false),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _showJoinPatientDialog(BuildContext context, CareNetworkBloc bloc) {
    final formKey = GlobalKey<FormState>();
    final codeController = TextEditingController();
    String selectedRelationship = 'Oğlu';

    final List<String> relationships = [
      'Oğlu',
      'Kızı',
      'Eşi',
      'Kardeşi',
      'Torunu',
      'Bakıcısı',
      'Hemşiresi',
      'Doktoru',
      'Diğer',
    ];

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            final theme = Theme.of(context);
            return AlertDialog(
              title: const Text('Yeni Hastaya Bağlan'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Hastanın oluşturduğu 6 haneli davet kodunu girerek onun takip ekibine katılın.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: codeController,
                        maxLength: 6,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 4,
                          color: theme.colorScheme.primary,
                        ),
                        textAlign: TextAlign.center,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [
                          TextInputFormatter.withFunction(
                            (oldVal, newVal) => newVal.copyWith(
                              text: newVal.text.toUpperCase(),
                            ),
                          ),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Davet Kodu',
                          counterText: '',
                          prefixIcon: Icon(Icons.vpn_key),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().length != 6) {
                            return 'Lütfen 6 haneli davet kodunu girin';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: selectedRelationship,
                        items: relationships.map((relation) {
                          return DropdownMenuItem<String>(
                            value: relation,
                            child: Text(relation),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              selectedRelationship = val;
                            });
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: 'Yakınlık Derecesi',
                          prefixIcon: Icon(Icons.people),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: AppButtonStyles.mediumOutlined(
                          context,
                          borderRadius: AppRadius.lg,
                        ),
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'İptal',
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: AppButtonStyles.mediumElevated(
                          context,
                          borderRadius: AppRadius.lg,
                        ),
                        onPressed: () {
                          if (formKey.currentState!.validate()) {
                            Navigator.pop(dialogContext);
                            bloc.add(
                              AcceptInviteClicked(
                                inviteCode: codeController.text.trim(),
                                relationship: selectedRelationship,
                              ),
                            );
                          }
                        },
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Bağlan',
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}
