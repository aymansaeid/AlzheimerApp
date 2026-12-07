import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../../auth/presentation/bloc/auth_state.dart';
import '../../../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../../feed/domain/entities/memory_content.dart';
import '../../../feed/presentation/bloc/memory_bloc.dart';
import '../../../feed/presentation/bloc/memory_event.dart';
import '../../../feed/presentation/bloc/memory_state.dart';
import '../../../feed/presentation/utils/relationship_resolver.dart';

/// Handles patient/uploader resolution and dispatching [CreateMemory]
/// for an audio post.
class RecordAudioSubmitter {
  const RecordAudioSubmitter._();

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
    required String audioPath,
    required String? explicitPatientId,
    required ValueChanged<bool> onPreparingChanged,
  }) async {
    final targetPatientId = _resolvePatientId(context, explicitPatientId);
    final uploaderId = _resolveUploaderId(context);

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
        file: File(audioPath),
        patientId: targetPatientId,
        contentType: MemoryContentType.voice,
        title: null,
        description: null,
        relationship: relationship,
        uploaderId: uploaderId,
      ),
    );
  }
}
