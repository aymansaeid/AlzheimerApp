import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/services/app_audio_player_service.dart';

import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../memory_content/features/feed/domain/entities/memory_content.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_bloc.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_event.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_state.dart';
import '../../../memory_content/features/feed/presentation/widgets/audio_post_card.dart';
import '../../../memory_content/features/feed/presentation/widgets/text_post_card.dart';

class UserSharedMemoriesSection extends StatefulWidget {
  final MemoryBloc userMemoryBloc;
  final MemoryBloc? parentMemoryBloc;
  final String userId;
  final String? patientId;
  final String currentUserId;
  final bool isCurrentUserAdmin;
  final bool isPatientView;

  const UserSharedMemoriesSection({
    super.key,
    required this.userMemoryBloc,
    this.parentMemoryBloc,
    required this.userId,
    required this.patientId,
    required this.currentUserId,
    required this.isCurrentUserAdmin,
    required this.isPatientView,
  });

  @override
  State<UserSharedMemoriesSection> createState() =>
      _UserSharedMemoriesSectionState();
}

class _UserSharedMemoriesSectionState extends State<UserSharedMemoriesSection> {
  String? _lastDeletedMemoryId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(context),
        const SizedBox(height: 8),
        _memoriesConsumer(),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        'Paylaşılan Anılar',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _memoriesConsumer() {
    return BlocConsumer<MemoryBloc, MemoryState>(
      bloc: widget.userMemoryBloc,
      listener: (context, state) {
        if (state is MemoryError) {
          AppSnackBar.showError(context, state.message);
        } else if (state is MemoryOperationSuccess) {
          if (_lastDeletedMemoryId != null) {
            widget.parentMemoryBloc?.add(
              RemoveMemoryLocally(_lastDeletedMemoryId!),
            );
            _lastDeletedMemoryId = null;
          }
          AppSnackBar.showSuccess(context, state.message);
        }
      },
      builder: (context, state) {
        final hasPatientId =
            widget.patientId != null && widget.patientId!.isNotEmpty;

        if (state is MemoryLoading || state is MemoryInitial) {
          if (!hasPatientId) {
            return _emptyState(context);
          }
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (state is MemoryError) {
          return AppErrorView(
            message: state.message,
            onRetry: hasPatientId
                ? () {
                    widget.userMemoryBloc.add(
                      LoadMemories(
                        patientId: widget.patientId!,
                        currentUserId: widget.currentUserId,
                        isPrimaryAdmin: widget.isCurrentUserAdmin,
                        uploaderId: widget.userId,
                      ),
                    );
                  }
                : null,
          );
        }

        if (state is MemoryLoaded) {
          if (state.memories.isEmpty) {
            return _emptyState(context);
          }
          return _memoriesList(state.memories);
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _memoriesList(List<MemoryContent> memories) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: memories.length,
      itemBuilder: (context, index) => _memoryCard(context, memories[index]),
    );
  }

  Widget _memoryCard(BuildContext context, MemoryContent memory) {
    final isOwner =
        widget.currentUserId.isNotEmpty &&
        memory.uploaderId == widget.currentUserId;
    final canDelete =
        !widget.isPatientView && (isOwner || widget.isCurrentUserAdmin);
    final canUpdate = !widget.isPatientView && isOwner;

    void onDelete() {
      _lastDeletedMemoryId = memory.id;
      widget.userMemoryBloc.add(DeleteMemory(memory.id));
    }

    Future<void> onUpdate() async {
      final result = await context.pushNamed(
        'create-post',
        queryParameters: {
          if (memory.patientId.isNotEmpty) 'patientId': memory.patientId,
        },
        extra: memory,
      );
      if (result == true && mounted) {
        // Anı güncellendikten sonraki yenilemede ses pozisyonlarını sıfırla.
        unawaited(
          getIt<AppAudioPlayerService>().stop(clearSavedPositions: true),
        );
        widget.userMemoryBloc.add(const RefreshMemories(silent: true));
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
  }

  Widget _emptyState(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 56,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            Text(
              'Henüz paylaşılmış bir anı yok.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
