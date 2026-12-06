import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../memory_content/features/feed/domain/entities/memory_content.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_bloc.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_event.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_state.dart';
import '../../../memory_content/features/feed/presentation/widgets/audio_post_card.dart';
import '../../../memory_content/features/feed/presentation/widgets/text_post_card.dart';
import '../../domain/entities/care_team_member.dart';
import '../bloc/care_network_bloc.dart';
import '../bloc/care_network_event.dart';
import '../bloc/care_network_state.dart';
import '../widgets/user_detail_card.dart';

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
  String? _lastDeletedMemoryId;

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
    final currentUserId =
        authState is AuthAuthenticated ? authState.user.id : '';

    return Scaffold(
      appBar: AppBar(
        title: Text(_isPatientView ? 'Yakın Detayı' : 'Bağlantı Detayı'),
      ),
      body: (_careNetworkBloc != null && !_isPatientView)
          ? BlocBuilder<CareNetworkBloc, CareNetworkState>(
              bloc: _careNetworkBloc,
              builder: (context, state) {
                if (state is CareNetworkLoaded) {
                  final targetTeam =
                      (widget.patientId != null &&
                              state.patientTeams.containsKey(widget.patientId))
                          ? state.patientTeams[widget.patientId]!
                          : state.patientTeams.values
                              .expand((team) => team)
                              .toList();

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
                    return _buildNotFound(context);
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
                          (state.isAdminForPatient[resolvedPatientId] ??
                              false)) ||
                      (_isCurrentUserAdminOverride ?? false);

                  return _buildScrollableBody(
                    context: context,
                    user: user,
                    resolvedPatientId: resolvedPatientId,
                    isCurrentUserAdmin: isCurrentUserAdmin,
                    currentUserId: currentUserId,
                  );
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
              : _buildNotFound(context)),
    );
  }

  Widget _buildNotFound(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            'Kullanıcı bulunamadı veya ağdan çıkarıldı.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildScrollableBody({
    required BuildContext context,
    required CareTeamMember user,
    required String? resolvedPatientId,
    required bool isCurrentUserAdmin,
    required String currentUserId,
  }) {
    final theme = Theme.of(context);
    final isMe = currentUserId.isNotEmpty && currentUserId == user.id;

    _loadUserMemoriesIfNeeded(
      resolvedPatientId,
      currentUserId,
      isCurrentUserAdmin,
    );

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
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
                    ),
                    if (!_isPatientView &&
                        !isMe &&
                        isCurrentUserAdmin &&
                        _careNetworkBloc != null &&
                        resolvedPatientId != null) ...[
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () => _showTransferAdminConfirmDialog(
                            context,
                            _careNetworkBloc!,
                            resolvedPatientId,
                            user.fullName,
                          ),
                          icon: const Icon(Icons.admin_panel_settings),
                          label: const Text(
                            'Yönetici Yap',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                            side: BorderSide(color: theme.colorScheme.error),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () => _showRemoveDialog(
                            context,
                            _careNetworkBloc!,
                            resolvedPatientId,
                            user.fullName,
                          ),
                          child: const Text(
                            'Bağlantıyı Kes',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Divider(height: 1),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Paylaşılan Anılar',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              BlocConsumer<MemoryBloc, MemoryState>(
                bloc: _userMemoryBloc,
                listener: (context, state) {
                  if (state is MemoryError) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: Colors.red,
                      ),
                    );
                  } else if (state is MemoryOperationSuccess) {
                    if (_lastDeletedMemoryId != null) {
                      _parentMemoryBloc?.add(
                        RemoveMemoryLocally(_lastDeletedMemoryId!),
                      );
                      _lastDeletedMemoryId = null;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  if (state is MemoryLoading || state is MemoryInitial) {
                    if (resolvedPatientId == null ||
                        resolvedPatientId.isEmpty) {
                      return _buildEmptyMemories();
                    }
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (state is MemoryError) {
                    return Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          Text(
                            state.message,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: resolvedPatientId != null &&
                                    resolvedPatientId.isNotEmpty
                                ? () {
                                    _userMemoryBloc.add(
                                      LoadMemories(
                                        patientId: resolvedPatientId,
                                        currentUserId: currentUserId,
                                        isPrimaryAdmin: isCurrentUserAdmin,
                                        uploaderId: widget.userId,
                                      ),
                                    );
                                  }
                                : null,
                            child: const Text('Tekrar Dene'),
                          ),
                        ],
                      ),
                    );
                  }

                  if (state is MemoryLoaded) {
                    if (state.memories.isEmpty) {
                      return _buildEmptyMemories();
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: state.memories.length,
                      itemBuilder: (context, index) {
                        final memory = state.memories[index];
                        final isOwner =
                            currentUserId.isNotEmpty &&
                            memory.uploaderId == currentUserId;
                        final canDelete =
                            !_isPatientView && (isOwner || isCurrentUserAdmin);
                        final canUpdate = !_isPatientView && isOwner;

                        void onDelete() {
                          _lastDeletedMemoryId = memory.id;
                          _userMemoryBloc.add(DeleteMemory(memory.id));
                        }

                        Future<void> onUpdate() async {
                          final result = await context.pushNamed(
                            'create-post',
                            queryParameters: {
                              if (memory.patientId.isNotEmpty)
                                'patientId': memory.patientId,
                            },
                            extra: memory,
                          );
                          if (result == true && mounted) {
                            _userMemoryBloc.add(
                              const RefreshMemories(silent: true),
                            );
                          }
                        }

                        if (memory.contentType == MemoryContentType.voice) {
                          return AudioPostCard(
                            key: ValueKey(memory.id),
                            memory: memory,
                            canDelete: canDelete,
                            onDelete: onDelete,
                          );
                        }
                        return TextPostCard(
                          key: ValueKey(memory.id),
                          memory: memory,
                          canDelete: canDelete,
                          canUpdate: canUpdate,
                          onDelete: onDelete,
                          onUpdate: onUpdate,
                        );
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyMemories() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 56,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              'Henüz paylaşılmış bir anı yok.',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRemoveDialog(
    BuildContext context,
    CareNetworkBloc careNetworkBloc,
    String patientId,
    String fullName,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Emin misiniz?'),
          content: Text(
            '$fullName adlı kullanıcıyı ağınızdan çıkarmak istediğinize emin misiniz? Bu işlem geri alınamaz.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Hayır',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                careNetworkBloc.add(
                  RemoveMemberClicked(
                    patientId: patientId,
                    followerId: widget.userId,
                  ),
                );
                context.pop();
              },
              child: Text(
                'Evet, Çıkar',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showTransferAdminConfirmDialog(
    BuildContext context,
    CareNetworkBloc careNetworkBloc,
    String patientId,
    String newAdminName,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Emin misiniz?'),
          content: const Text(
            'Yöneticilik yetkilerini devrederseniz, bu hastanın ayarlarını bir daha değiştiremezsiniz ve kimseyi takımdan çıkaramazsınız.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                careNetworkBloc.add(
                  TransferAdminClicked(
                    patientId: patientId,
                    newAdminId: widget.userId,
                  ),
                );
                context.pop();
              },
              child: const Text('Onayla'),
            ),
          ],
        );
      },
    );
  }
}
