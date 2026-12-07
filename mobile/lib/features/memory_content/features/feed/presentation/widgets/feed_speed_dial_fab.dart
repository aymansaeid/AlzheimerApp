import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../bloc/memory_bloc.dart';
import '../bloc/memory_state.dart';
import 'speed_dial_fab.dart';

class FeedSpeedDialFab extends StatelessWidget {
  final GlobalKey<SpeedDialFabState> fabKey;
  final VoidCallback onPostCreated;

  const FeedSpeedDialFab({
    super.key,
    required this.fabKey,
    required this.onPostCreated,
  });

  String _resolvePatientId(BuildContext context) {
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
    return '';
  }

  Future<void> _openRoute(BuildContext context, String routeName) async {
    final patientId = _resolvePatientId(context);
    final result = await context.pushNamed(
      routeName,
      queryParameters: {
        if (patientId.isNotEmpty) 'patientId': patientId,
      },
    );
    if (result == true && context.mounted) {
      onPostCreated();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SpeedDialFab(
      key: fabKey,
      onRecordAudioTap: () => _openRoute(context, 'record-audio'),
      onCreatePostTap: () => _openRoute(context, 'create-post'),
    );
  }
}
