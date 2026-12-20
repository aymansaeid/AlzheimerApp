import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/widgets/tab_scroll_to_top_scope.dart';

import '../../../../../care_network/domain/entities/care_team_member.dart';
import '../../../../../care_network/presentation/bloc/care_network_bloc.dart';
import '../../../../../care_network/presentation/bloc/care_network_event.dart';
import '../../../../../care_network/presentation/bloc/care_network_state.dart';
import '../../../../../caregiver/domain/entities/followed_patient.dart';
import '../../../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../domain/entities/memory_content.dart';
import '../bloc/memory_bloc.dart';
import '../bloc/memory_event.dart';
import '../bloc/memory_state.dart';
import 'audio_post_card.dart';
import 'text_post_card.dart';

class FeedMemoriesListView extends StatelessWidget {
  final MemoryLoaded state;
  final bool isCaregiver;
  final bool? dashboardIsAdmin;
  final VoidCallback onRefreshNeeded;

  const FeedMemoriesListView({
    super.key,
    required this.state,
    required this.isCaregiver,
    this.dashboardIsAdmin,
    required this.onRefreshNeeded,
  });

  @override
  Widget build(BuildContext context) {
    return TabScrollToTopListener(
      builder: (context, scrollController) => ListView.builder(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 80, top: 4),
        itemCount: state.memories.length,
        itemBuilder: (context, index) =>
            _buildPostCard(context, state.memories[index]),
      ),
    );
  }

  Widget _buildPostCard(BuildContext context, MemoryContent memory) {
    final isOwner =
        state.currentUserId.isNotEmpty &&
        memory.uploaderId == state.currentUserId;
    final effectiveIsPrimaryAdmin = isCaregiver && dashboardIsAdmin != null
        ? dashboardIsAdmin!
        : state.isPrimaryAdmin;
    final canDelete = isOwner || effectiveIsPrimaryAdmin;
    final canUpdate = isOwner;

    void onDelete() {
      context.read<MemoryBloc>().add(DeleteMemory(memory.id));
    }

    final VoidCallback? onAuthorTap = memory.uploaderId.isEmpty
        ? null
        : () => _openAuthorDetail(context, memory, effectiveIsPrimaryAdmin);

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
      onUpdate: () => _openUpdatePost(context, memory),
      onAuthorTap: onAuthorTap,
    );
  }

  Future<void> _openUpdatePost(
    BuildContext context,
    MemoryContent memory,
  ) async {
    final result = await context.pushNamed(
      'create-post',
      queryParameters: {
        if (state.patientId.isNotEmpty) 'patientId': state.patientId,
      },
      extra: memory,
    );
    if (result == true && context.mounted) {
      onRefreshNeeded();
    }
  }

  void _openAuthorDetail(
    BuildContext context,
    MemoryContent memory,
    bool effectiveIsPrimaryAdmin,
  ) {
    final displayName =
        (memory.uploaderName != null && memory.uploaderName!.isNotEmpty)
        ? memory.uploaderName!
        : (memory.relationship.isNotEmpty ? memory.relationship : 'Yakını');

    final fallbackUser = CareTeamMember(
      id: memory.uploaderId,
      fullName: displayName,
      role: 'Viewer',
      joinedAt: DateTime.tryParse(memory.createdAt) ?? DateTime.now(),
      profilePhotoUrl: memory.uploaderProfilePhotoUrl,
      relationshipType: memory.relationship,
    );
    final parentMemoryBloc = context.read<MemoryBloc>();

    if (!isCaregiver) {
      context.pushNamed(
        'user_detail',
        pathParameters: {'id': memory.uploaderId},
        queryParameters: {
          if (state.patientId.isNotEmpty) 'patientId': state.patientId,
        },
        extra: {
          'user': fallbackUser,
          'memoryBloc': parentMemoryBloc,
          'isPatientView': true,
        },
      );
      return;
    }

    CareNetworkBloc? careNetworkBloc;
    try {
      careNetworkBloc = context.read<CareNetworkBloc>();
    } catch (_) {}

    _syncCareNetworkIfNeeded(context, careNetworkBloc);

    context.pushNamed(
      'user_detail',
      pathParameters: {'id': memory.uploaderId},
      queryParameters: {
        if (state.patientId.isNotEmpty) 'patientId': state.patientId,
      },
      extra: {
        'bloc': ?careNetworkBloc,
        'user': fallbackUser,
        'memoryBloc': parentMemoryBloc,
        'isPatientView': false,
        'isCurrentUserAdmin': effectiveIsPrimaryAdmin,
      },
    );
  }

  void _syncCareNetworkIfNeeded(
    BuildContext context,
    CareNetworkBloc? careNetworkBloc,
  ) {
    if (careNetworkBloc == null ||
        careNetworkBloc.state is! CareNetworkInitial) {
      return;
    }

    List<FollowedPatient> patients = [];
    try {
      final dashboardState = context.read<DashboardBloc>().state;
      if (dashboardState is DashboardLoaded) {
        patients = dashboardState.patients;
      } else if (dashboardState is DashboardLoading) {
        patients = dashboardState.patients ?? [];
      } else if (dashboardState is DashboardError) {
        patients = dashboardState.patients ?? [];
      }
    } catch (_) {}

    careNetworkBloc.add(
      FetchCareNetwork(state.currentUserId, patients: patients),
    );
  }
}
