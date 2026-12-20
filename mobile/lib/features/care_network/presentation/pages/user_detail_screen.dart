import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/services/app_audio_player_service.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_bloc.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_event.dart';
import '../../domain/entities/care_team_member.dart';
import '../bloc/care_network_bloc.dart';
import '../bloc/care_network_event.dart';
import '../bloc/care_network_state.dart';
import '../widgets/edit_relationship_dialog.dart';
import '../widgets/remove_member_dialog.dart';
import '../widgets/transfer_admin_confirm_dialog.dart';
import '../widgets/user_admin_actions.dart';
import '../widgets/user_detail_card.dart';
import '../widgets/user_not_found_view.dart';
import '../widgets/user_shared_memories_section.dart';

class UserDetailScreen extends StatefulWidget {
  final String userId;
  final String? patientId;

  const UserDetailScreen({super.key, required this.userId, this.patientId});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  late final MemoryBloc _userMemoryBloc;
  CareNetworkBloc? _careNetworkBloc;
  CareTeamMember? _initialUser;
  MemoryBloc? _parentMemoryBloc;
  bool _isPatientView = false;
  bool? _isCurrentUserAdminOverride;
  bool _didInitExtra = false;
  String? _loadedMemoriesPatientId;

  @override
  void initState() {
    super.initState();
    _userMemoryBloc = getIt<MemoryBloc>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitExtra) {
      _didInitExtra = true;
      final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
      _careNetworkBloc = extra?['bloc'] as CareNetworkBloc?;
      _initialUser = extra?['user'] as CareTeamMember?;
      _parentMemoryBloc = extra?['memoryBloc'] as MemoryBloc?;
      _isPatientView = extra?['isPatientView'] as bool? ?? false;
      _isCurrentUserAdminOverride = extra?['isCurrentUserAdmin'] as bool?;
    }
  }

  @override
  void dispose() {
    _userMemoryBloc.close();
    super.dispose();
  }

  void _loadUserMemoriesIfNeeded(
    String? patientId,
    String currentUserId,
    bool isAdmin,
  ) {
    if (patientId == null ||
        patientId.isEmpty ||
        _loadedMemoriesPatientId == patientId) {
      return;
    }
    _loadedMemoriesPatientId = patientId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _userMemoryBloc.add(
        LoadMemories(
          patientId: patientId,
          currentUserId: currentUserId,
          isPrimaryAdmin: isAdmin,
          uploaderId: widget.userId,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    final currentUserId = authState is AuthAuthenticated
        ? authState.user.id
        : '';

    return Scaffold(
      appBar: AppBar(
        title: Text(_isPatientView ? 'Yakın Detayı' : 'Bağlantı Detayı'),
      ),
      body: (_careNetworkBloc != null && !_isPatientView)
          ? BlocBuilder<CareNetworkBloc, CareNetworkState>(
              bloc: _careNetworkBloc,
              buildWhen: (_, state) =>
                  state is CareNetworkLoaded ||
                  state is CareNetworkLoading ||
                  state is CareNetworkInitial,
              builder: (context, state) {
                if (state is CareNetworkLoaded) {
                  return _buildNetworkLoaded(state, context, currentUserId);
                }

                if (_initialUser != null) {
                  return _buildScrollableBody(
                    context: context,
                    user: _initialUser!,
                    resolvedPatientId: widget.patientId,
                    isCurrentUserAdmin: _isCurrentUserAdminOverride ?? false,
                    currentUserId: currentUserId,
                  );
                }

                return const Center(child: CircularProgressIndicator());
              },
            )
          : (_initialUser != null
                ? _buildScrollableBody(
                    context: context,
                    user: _initialUser!,
                    resolvedPatientId: widget.patientId,
                    isCurrentUserAdmin: _isCurrentUserAdminOverride ?? false,
                    currentUserId: currentUserId,
                  )
                : const UserNotFoundView()),
    );
  }

  Widget _buildNetworkLoaded(
    CareNetworkLoaded state,
    BuildContext context,
    String currentUserId,
  ) {
    final targetTeam =
        (widget.patientId != null &&
            state.patientTeams.containsKey(widget.patientId))
        ? state.patientTeams[widget.patientId]!
        : state.patientTeams.values.expand((team) => team).toList();

    final userIndex = targetTeam.indexWhere(
      (u) => u.id == widget.userId,
    );

    CareTeamMember? user;
    if (userIndex != -1) {
      user = targetTeam[userIndex];
    } else {
      user = _initialUser;
    }

    if (user == null) {
      return const UserNotFoundView();
    }

    String? resolvedPatientId = widget.patientId;
    if (resolvedPatientId == null) {
      for (final entry in state.patientTeams.entries) {
        if (entry.value.any((u) => u.id == widget.userId)) {
          resolvedPatientId = entry.key;
          break;
        }
      }
    }

    final bool isCurrentUserAdmin =
        (resolvedPatientId != null &&
            (state.isAdminForPatient[resolvedPatientId] ?? false)) ||
        (_isCurrentUserAdminOverride ?? false);

    return _buildScrollableBody(
      context: context,
      user: user,
      resolvedPatientId: resolvedPatientId,
      isCurrentUserAdmin: isCurrentUserAdmin,
      currentUserId: currentUserId,
      isUpdatingRelationship: state.isUpdatingRelationship,
    );
  }

  Widget _buildScrollableBody({
    required BuildContext context,
    required CareTeamMember user,
    required String? resolvedPatientId,
    required bool isCurrentUserAdmin,
    required String currentUserId,
    bool isUpdatingRelationship = false,
  }) {
    final isMe = currentUserId.isNotEmpty && currentUserId == user.id;
    final canEditRelationship =
        !_isPatientView &&
        _careNetworkBloc != null &&
        resolvedPatientId != null &&
        (isMe || isCurrentUserAdmin);

    _loadUserMemoriesIfNeeded(
      resolvedPatientId,
      currentUserId,
      isCurrentUserAdmin,
    );

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          // Manuel yenilemede aktif sesi durdur ve kayıtlı süreleri 00:00'a sıfırla.
          unawaited(
            getIt<AppAudioPlayerService>().stop(clearSavedPositions: true),
          );
          if (resolvedPatientId != null && resolvedPatientId.isNotEmpty) {
            _userMemoryBloc.add(
              RefreshMemories(
                patientId: resolvedPatientId,
                currentUserId: currentUserId,
                isPrimaryAdmin: isCurrentUserAdmin,
                uploaderId: widget.userId,
                silent: true,
              ),
            );
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    UserDetailCard(
                      user: user,
                      isMe: isMe,
                      isPatientView: _isPatientView,
                      canEditRelationship: canEditRelationship,
                      isUpdatingRelationship: isUpdatingRelationship,
                      onEditRelationship: canEditRelationship
                          ? () => EditRelationshipDialog.show(
                              context,
                              currentRelationship: user.relationshipType,
                              onSave: (relationship) {
                                _careNetworkBloc!.add(
                                  UpdateMemberRelationshipClicked(
                                    patientId: resolvedPatientId,
                                    followerId: user.id,
                                    relationship: relationship,
                                  ),
                                );
                              },
                            )
                          : null,
                    ),
                    if (!_isPatientView &&
                        !isMe &&
                        isCurrentUserAdmin &&
                        _careNetworkBloc != null &&
                        resolvedPatientId != null) ...[
                      const SizedBox(height: 24),
                      UserAdminActions(
                        onTransferAdmin: () => TransferAdminConfirmDialog.show(
                          context,
                          onConfirm: () {
                            _careNetworkBloc!.add(
                              TransferAdminClicked(
                                patientId: resolvedPatientId,
                                newAdminId: widget.userId,
                              ),
                            );
                            context.pop();
                          },
                        ),
                        onRemoveMember: () => RemoveMemberDialog.show(
                          context,
                          fullName: user.fullName,
                          onConfirm: () {
                            _careNetworkBloc!.add(
                              RemoveMemberClicked(
                                patientId: resolvedPatientId,
                                followerId: widget.userId,
                              ),
                            );
                            context.pop();
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Divider(height: 1),
              const SizedBox(height: 16),
              UserSharedMemoriesSection(
                userMemoryBloc: _userMemoryBloc,
                parentMemoryBloc: _parentMemoryBloc,
                userId: widget.userId,
                patientId: resolvedPatientId,
                currentUserId: currentUserId,
                isCurrentUserAdmin: isCurrentUserAdmin,
                isPatientView: _isPatientView,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
