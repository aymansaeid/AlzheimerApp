import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../../core/di/injection.dart';
import '../../../../../../core/widgets/app_error_view.dart';
import '../../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../../auth/presentation/bloc/auth_state.dart';
import '../../../../../care_network/domain/entities/care_team_member.dart';
import '../../../../../care_network/presentation/bloc/care_network_bloc.dart';
import '../../../../../care_network/presentation/bloc/care_network_event.dart';
import '../../../../../care_network/presentation/bloc/care_network_state.dart';
import '../../../../../caregiver/domain/entities/followed_patient.dart';
import '../../../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../../../../caregiver/presentation/widgets/active_patient_switcher_chip.dart';
import '../../domain/entities/memory_content.dart';
import '../bloc/memory_bloc.dart';
import '../bloc/memory_event.dart';
import '../bloc/memory_state.dart';
import '../widgets/audio_post_card.dart';
import '../widgets/speed_dial_fab.dart';
import '../widgets/text_post_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final GlobalKey<SpeedDialFabState> _fabKey = GlobalKey<SpeedDialFabState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMemories();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) {
      _closeFab();
    }
  }

  void _closeFab() {
    _fabKey.currentState?.close();
  }

  void _handlePointerDown(PointerDownEvent event) {
    final fabState = _fabKey.currentState;
    if (fabState == null || !fabState.isOpen) return;

    final renderBox =
        _fabKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final localOffset = renderBox.globalToLocal(event.position);
      if (renderBox.size.contains(localOffset)) {
        return;
      }
    }
    fabState.close();
  }

  void _loadMemories() {
    String? patientId;
    String currentUserId = '';
    bool isPrimaryAdmin = false;

    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      currentUserId = authState.user.id;
      final role = authState.user.role.toLowerCase();
      if (role == 'patient') {
        patientId = authState.user.id;
        isPrimaryAdmin = false;
      } else if (role == 'caregiver' || role == 'follower') {
        try {
          final dashboardState = context.read<DashboardBloc>().state;
          if (dashboardState is DashboardLoaded) {
            patientId = dashboardState.summary.patientId;
            isPrimaryAdmin = dashboardState.isCurrentPatientAdmin;
          }
        } catch (_) {}
      }
    }

    if (patientId != null && patientId.isNotEmpty) {
      context.read<MemoryBloc>().add(
        LoadMemories(
          patientId: patientId,
          currentUserId: currentUserId,
          isPrimaryAdmin: isPrimaryAdmin,
        ),
      );
    }
  }

  void _refreshMemories() {
    String? patientId;
    String currentUserId = '';
    bool isPrimaryAdmin = false;

    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      currentUserId = authState.user.id;
      final role = authState.user.role.toLowerCase();
      if (role == 'patient') {
        patientId = authState.user.id;
        isPrimaryAdmin = false;
      } else if (role == 'caregiver' || role == 'follower') {
        try {
          final dashboardState = context.read<DashboardBloc>().state;
          if (dashboardState is DashboardLoaded) {
            patientId = dashboardState.summary.patientId;
            isPrimaryAdmin = dashboardState.isCurrentPatientAdmin;
          }
        } catch (_) {}
      }
    }

    context.read<MemoryBloc>().add(
      RefreshMemories(
        patientId: patientId,
        currentUserId: currentUserId,
        isPrimaryAdmin: isPrimaryAdmin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // If MemoryBloc is not in the ancestor tree, provide it
    bool hasMemoryBloc = false;
    try {
      context.read<MemoryBloc>();
      hasMemoryBloc = true;
    } catch (_) {}

    if (!hasMemoryBloc) {
      return BlocProvider(
        create: (_) => getIt<MemoryBloc>(),
        child: Builder(
          builder: (nestedContext) => _buildView(nestedContext),
        ),
      );
    }

    return _buildView(context);
  }

  Widget _buildView(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      bloc: getIt<AuthBloc>(),
      builder: (context, authState) {
        bool isCaregiver = false;
        if (authState is AuthAuthenticated) {
          final role = authState.user.role.toLowerCase();
          isCaregiver = role == 'caregiver' || role == 'follower';
        }

        DashboardBloc? dashboardBloc;
        if (isCaregiver) {
          try {
            dashboardBloc = context.read<DashboardBloc>();
          } catch (_) {}
        }

        Widget buildScaffold(DashboardState? dashboardState) => Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _handlePointerDown,
          child: Scaffold(
            appBar: AppBar(
              title: Text(isCaregiver ? 'Anılar' : 'Anılarım'),
              actions: [
                if (isCaregiver) const ActivePatientSwitcherChip(),
              ],
            ),
            floatingActionButton: !isCaregiver
                ? null
                : SpeedDialFab(
                    key: _fabKey,
                    onRecordAudioTap: () async {
                    String patientId = '';
                    final memoryState = context.read<MemoryBloc>().state;
                    if (memoryState is MemoryLoaded) {
                      patientId = memoryState.patientId;
                    }
                    if (patientId.isEmpty) {
                      try {
                        final dashboardState =
                            context.read<DashboardBloc>().state;
                        if (dashboardState is DashboardLoaded) {
                          patientId = dashboardState.summary.patientId;
                        }
                      } catch (_) {}
                    }
                    final result = await context.pushNamed(
                      'record-audio',
                      queryParameters: {
                        if (patientId.isNotEmpty) 'patientId': patientId,
                      },
                    );
                    if (result == true && mounted) {
                      _refreshMemories();
                    }
                  },
                  onCreatePostTap: () async {
                    String patientId = '';
                    final memoryState = context.read<MemoryBloc>().state;
                    if (memoryState is MemoryLoaded) {
                      patientId = memoryState.patientId;
                    }
                    if (patientId.isEmpty) {
                      try {
                        final dashboardState =
                            context.read<DashboardBloc>().state;
                        if (dashboardState is DashboardLoaded) {
                          patientId = dashboardState.summary.patientId;
                        }
                      } catch (_) {}
                    }
                    final result = await context.pushNamed(
                      'create-post',
                      queryParameters: {
                        if (patientId.isNotEmpty) 'patientId': patientId,
                      },
                    );
                    if (result == true && mounted) {
                      _refreshMemories();
                    }
                  },
                ),
            body: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification ||
                    notification is ScrollUpdateNotification) {
                  _closeFab();
                }
                return false;
              },
              child: BlocConsumer<MemoryBloc, MemoryState>(
            listener: (context, state) {
              if (state is MemoryError) {
                AppSnackBar.showError(context, state.message);
              } else if (state is MemoryOperationSuccess) {
                AppSnackBar.showSuccess(context, state.message);
              }
            },
            builder: (context, state) {
              if (state is MemoryLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is MemoryError) {
                return AppErrorView(
                  message: state.message,
                  onRetry: _loadMemories,
                );
              }

              if (state is MemoryLoaded) {
                return RefreshIndicator(
                  onRefresh: () async {
                    _refreshMemories();
                  },
                  child: state.memories.isEmpty
                      ? LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.photo_library_outlined,
                                      size: 64,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant
                                          .withValues(alpha: 0.6),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Henüz bir anı paylaşılmamış.',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 80, top: 4),
                          itemCount: state.memories.length,
                          itemBuilder: (context, index) {
                            final memory = state.memories[index];
                            final isOwner =
                                state.currentUserId.isNotEmpty &&
                                memory.uploaderId == state.currentUserId;
                            final effectiveIsPrimaryAdmin =
                                isCaregiver && dashboardState is DashboardLoaded
                                    ? dashboardState.isCurrentPatientAdmin
                                    : state.isPrimaryAdmin;
                            final canDelete =
                                isOwner || effectiveIsPrimaryAdmin;
                            final canUpdate = isOwner;

                            void onDelete() {
                              context.read<MemoryBloc>().add(
                                DeleteMemory(memory.id),
                              );
                            }

                            Future<void> onUpdate() async {
                              final result = await context.pushNamed(
                                'create-post',
                                queryParameters: {
                                  if (state.patientId.isNotEmpty)
                                    'patientId': state.patientId,
                                },
                                extra: memory,
                              );
                              if (result == true && mounted) {
                                _refreshMemories();
                              }
                            }

                            final VoidCallback? onAuthorTap =
                                memory.uploaderId.isEmpty
                                ? null
                                : () {
                                    final displayName =
                                        (memory.uploaderName != null &&
                                            memory.uploaderName!.isNotEmpty)
                                        ? memory.uploaderName!
                                        : (memory.relationship.isNotEmpty
                                              ? memory.relationship
                                              : 'Yakını');
                                    final fallbackUser = CareTeamMember(
                                      id: memory.uploaderId,
                                      fullName: displayName,
                                      role: 'Viewer',
                                      joinedAt:
                                          DateTime.tryParse(memory.createdAt) ??
                                          DateTime.now(),
                                      profilePhotoUrl: memory.uploaderProfilePhotoUrl,
                                      relationshipType: memory.relationship,
                                    );
                                    final parentMemoryBloc = context
                                        .read<MemoryBloc>();

                                    if (isCaregiver) {
                                      CareNetworkBloc? careNetworkBloc;
                                      try {
                                        careNetworkBloc = context
                                            .read<CareNetworkBloc>();
                                      } catch (_) {}

                                      if (careNetworkBloc != null &&
                                          careNetworkBloc.state
                                              is CareNetworkInitial) {
                                        List<FollowedPatient> patients = [];
                                        try {
                                          final dashboardState = context
                                              .read<DashboardBloc>()
                                              .state;
                                          if (dashboardState
                                              is DashboardLoaded) {
                                            patients = dashboardState.patients;
                                          } else if (dashboardState
                                              is DashboardLoading) {
                                            patients =
                                                dashboardState.patients ?? [];
                                          } else if (dashboardState
                                              is DashboardError) {
                                            patients =
                                                dashboardState.patients ?? [];
                                          }
                                        } catch (_) {}
                                        careNetworkBloc.add(
                                          FetchCareNetwork(
                                            state.currentUserId,
                                            patients: patients,
                                          ),
                                        );
                                      }

                                      context.pushNamed(
                                        'user_detail',
                                        pathParameters: {
                                          'id': memory.uploaderId,
                                        },
                                        queryParameters: {
                                          if (state.patientId.isNotEmpty)
                                            'patientId': state.patientId,
                                        },
                                        extra: {
                                          'bloc': ?careNetworkBloc,
                                          'user': fallbackUser,
                                          'memoryBloc': parentMemoryBloc,
                                          'isPatientView': false,
                                          'isCurrentUserAdmin':
                                              effectiveIsPrimaryAdmin,
                                        },
                                      );
                                    } else {
                                      context.pushNamed(
                                        'user_detail',
                                        pathParameters: {
                                          'id': memory.uploaderId,
                                        },
                                        queryParameters: {
                                          if (state.patientId.isNotEmpty)
                                            'patientId': state.patientId,
                                        },
                                        extra: {
                                          'user': fallbackUser,
                                          'memoryBloc': parentMemoryBloc,
                                          'isPatientView': true,
                                        },
                                      );
                                    }
                                  };

                            if (memory.contentType == MemoryContentType.voice) {
                              return AudioPostCard(
                                key: ValueKey(memory.id),
                                memory: memory,
                                canDelete: canDelete,
                                onDelete: onDelete,
                                onAuthorTap: onAuthorTap,
                              );
                            }
                            return TextPostCard(
                              key: ValueKey(memory.id),
                              memory: memory,
                              canDelete: canDelete,
                              canUpdate: canUpdate,
                              onDelete: onDelete,
                              onUpdate: onUpdate,
                              onAuthorTap: onAuthorTap,
                            );
                          },
                        ),
                );
              }

              return const SizedBox.shrink();
            },
          ),
            ),
          ),
        );

        // For caregivers, auto-load memories and sync admin status with DashboardBloc
        if (isCaregiver && dashboardBloc != null) {
          return BlocConsumer<DashboardBloc, DashboardState>(
            bloc: dashboardBloc,
            buildWhen: (previous, current) {
              final prevAdmin = previous is DashboardLoaded
                  ? previous.isCurrentPatientAdmin
                  : null;
              final currAdmin = current is DashboardLoaded
                  ? current.isCurrentPatientAdmin
                  : null;
              return prevAdmin != currAdmin;
            },
            listenWhen: (previous, current) {
              if (current is! DashboardLoaded) return false;
              final memState = context.read<MemoryBloc>().state;
              if (memState is MemoryLoaded) {
                return memState.patientId != current.summary.patientId ||
                    memState.isPrimaryAdmin != current.isCurrentPatientAdmin;
              }
              if (memState is MemoryLoading) {
                return false;
              }
              return true;
            },
            listener: (context, state) {
              if (state is DashboardLoaded) {
                final auth = context.read<AuthBloc>().state;
                final userId = auth is AuthAuthenticated ? auth.user.id : '';
                final memoryState = context.read<MemoryBloc>().state;
                final isSamePatient = memoryState is MemoryLoaded &&
                    memoryState.patientId == state.summary.patientId;

                if (isSamePatient) {
                  context.read<MemoryBloc>().add(
                    RefreshMemories(
                      patientId: state.summary.patientId,
                      currentUserId: userId,
                      isPrimaryAdmin: state.isCurrentPatientAdmin,
                      silent: true,
                    ),
                  );
                } else {
                  context.read<MemoryBloc>().add(
                    LoadMemories(
                      patientId: state.summary.patientId,
                      currentUserId: userId,
                      isPrimaryAdmin: state.isCurrentPatientAdmin,
                    ),
                  );
                }
              }
            },
            builder: (context, dashboardState) => buildScaffold(dashboardState),
          );
        }

        return buildScaffold(null);
      },
    );
  }
}
