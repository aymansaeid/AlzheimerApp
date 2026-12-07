import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../../auth/presentation/bloc/auth_state.dart'
    show AuthAuthenticated;
import '../../../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../../feed/domain/entities/memory_content.dart';
import '../../../feed/presentation/bloc/memory_bloc.dart';
import '../../../feed/presentation/bloc/memory_event.dart';
import '../../../feed/presentation/bloc/memory_state.dart';
import '../../../feed/presentation/utils/relationship_resolver.dart';
import '../cubit/create_post_state.dart';

/// Handles patient/uploader resolution, edit diffing, and dispatching
/// [CreateMemory] or [UpdateMemory] for [CreatePostScreen].
class CreatePostSubmitter {
  const CreatePostSubmitter._();

  static String _resolvePatientId(
    BuildContext context,
    String? explicitPatientId,
  ) {
    if (explicitPatientId != null && explicitPatientId.isNotEmpty) {
      return explicitPatientId;
    }

    final memoryState = context.read<MemoryBloc>().state;
    if (memoryState is MemoryLoaded && memoryState.patientId.isNotEmpty) {
      return memoryState.patientId;
    }

    try {
      final dashboardState = context.read<DashboardBloc>().state;
      if (dashboardState is DashboardLoaded) {
        return dashboardState.summary.patientId;
      }
    } catch (_) {}

    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      return authState.user.id;
    }

    return '';
  }

  static String _resolveUploaderId(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    return authState is AuthAuthenticated ? authState.user.id : '';
  }

  static Future<void> submit({
    required BuildContext context,
    required CreatePostState postState,
    required String? explicitPatientId,
    required MemoryContent? memoryToEdit,
    required String title,
    required String content,
    required ValueChanged<bool> onPreparingChanged,
  }) async {
    final targetPatientId = _resolvePatientId(context, explicitPatientId);
    final uploaderId = _resolveUploaderId(context);
    final trimmedTitle = title.trim();
    final trimmedContent = content.trim();

    if (memoryToEdit != null) {
      _submitEdit(
        context: context,
        memory: memoryToEdit,
        postState: postState,
        targetPatientId: targetPatientId,
        trimmedTitle: trimmedTitle,
        trimmedContent: trimmedContent,
      );
      return;
    }

    onPreparingChanged(true);
    String relationship = 'Yakını';
    try {
      relationship = await resolveUploaderRelationship(
        context: context,
        patientId: targetPatientId,
        uploaderId: uploaderId,
      );
    } finally {
      onPreparingChanged(false);
    }
    if (!context.mounted) return;

    context.read<MemoryBloc>().add(
      CreateMemory(
        file: postState.selectedImage,
        patientId: targetPatientId,
        contentType: MemoryContentType.photo,
        title: trimmedTitle.isNotEmpty ? trimmedTitle : null,
        description: trimmedContent.isNotEmpty ? trimmedContent : null,
        relationship: relationship,
        uploaderId: uploaderId,
      ),
    );
  }

  static void _submitEdit({
    required BuildContext context,
    required MemoryContent memory,
    required CreatePostState postState,
    required String targetPatientId,
    required String trimmedTitle,
    required String trimmedContent,
  }) {
    final originalTitle = (memory.title ?? '').trim();
    final originalContent = (memory.description ?? '').trim();
    final hadOriginalImage = memory.fileUrl.trim().isNotEmpty;

    final String? titleToSend = trimmedTitle != originalTitle
        ? trimmedTitle
        : null;
    final String? descriptionToSend = trimmedContent != originalContent
        ? trimmedContent
        : null;
    final newFile = postState.selectedImage;
    final bool removeExistingFile =
        hadOriginalImage &&
        newFile == null &&
        (postState.existingImageUrl == null ||
            postState.existingImageUrl!.trim().isEmpty);

    if (titleToSend == null &&
        descriptionToSend == null &&
        newFile == null &&
        !removeExistingFile) {
      context.pop(false);
      return;
    }

    context.read<MemoryBloc>().add(
      UpdateMemory(
        memoryId: memory.id,
        patientId: memory.patientId.isNotEmpty
            ? memory.patientId
            : targetPatientId,
        newFile: newFile,
        removeExistingFile: removeExistingFile,
        title: titleToSend,
        description: descriptionToSend,
      ),
    );
  }
}
