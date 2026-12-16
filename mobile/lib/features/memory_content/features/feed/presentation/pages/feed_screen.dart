import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../../core/di/injection.dart';
import '../../../../../../core/services/app_audio_player_service.dart';
import '../../../../../../core/widgets/app_error_view.dart';
import '../../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../../auth/presentation/bloc/auth_state.dart';
import '../../../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../../../../caregiver/presentation/widgets/active_patient_switcher_chip.dart';
import '../bloc/memory_bloc.dart';
import '../bloc/memory_event.dart';
import '../bloc/memory_state.dart';
import '../widgets/feed_empty_state.dart';
import '../widgets/feed_memories_list_view.dart';
import '../widgets/feed_speed_dial_fab.dart';
import '../widgets/speed_dial_fab.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMemories());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) {
      _closeFab();
    }
  }

  void _closeFab() => _fabKey.currentState?.close();

  void _handlePointerDown(PointerDownEvent event) {
    final fabState = _fabKey.currentState;
    if (fabState == null || !fabState.isOpen) return;

    final renderBox = _fabKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final localOffset = renderBox.globalToLocal(event.position);
      if (renderBox.size.contains(localOffset)) return;
    }
    fabState.close();
  }

  ({String? patientId, String currentUserId, bool isPrimaryAdmin})
  _resolveMemoryContext() {
    String? patientId;
    String currentUserId = '';
    bool isPrimaryAdmin = false;

    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      currentUserId = authState.user.id;
      final role = authState.user.role.toLowerCase();
      if (role == 'patient') {
        patientId = authState.user.id;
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

    return (
      patientId: patientId,
      currentUserId: currentUserId,
      isPrimaryAdmin: isPrimaryAdmin,
    );
  }

  void _loadMemories() {
    final resolved = _resolveMemoryContext();
    if (resolved.patientId != null && resolved.patientId!.isNotEmpty) {
      context.read<MemoryBloc>().add(
        LoadMemories(
          patientId: resolved.patientId!,
          currentUserId: resolved.currentUserId,
          isPrimaryAdmin: resolved.isPrimaryAdmin,
        ),
      );
    }
  }

  void _refreshMemories() {
    // Manuel yenileme veya yeni anı ekleme/güncelleme sonrası aktif sesi durdur
    // ve tüm ses kartlarının kaldığı pozisyonları 00:00'a sıfırla.
    unawaited(getIt<AppAudioPlayerService>().stop(clearSavedPositions: true));
    final resolved = _resolveMemoryContext();
    context.read<MemoryBloc>().add(
      RefreshMemories(
        patientId: resolved.patientId,
        currentUserId: resolved.currentUserId,
        isPrimaryAdmin: resolved.isPrimaryAdmin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool hasMemoryBloc = false;
    try {
      context.read<MemoryBloc>();
      hasMemoryBloc = true;
    } catch (_) {}

    if (!hasMemoryBloc) {
      return BlocProvider(
        create: (_) => getIt<MemoryBloc>(),
        child: Builder(builder: _buildView),
      );
    }

    return _buildView(context);
  }

  Widget _buildView(BuildContext context) {
    final isCaregiver = context.select<AuthBloc, bool>((bloc) {
      final authState = bloc.state;
      if (authState is! AuthAuthenticated) return false;
      final role = authState.user.role.toLowerCase();
      return role == 'caregiver' || role == 'follower';
    });

    DashboardBloc? dashboardBloc;
    if (isCaregiver) {
      try {
        dashboardBloc = context.read<DashboardBloc>();
      } catch (_) {}
    }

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
          return memState is! MemoryLoading;
        },
        listener: (context, state) {
          if (state is DashboardLoaded) {
            final auth = context.read<AuthBloc>().state;
            final userId = auth is AuthAuthenticated ? auth.user.id : '';
            final memoryState = context.read<MemoryBloc>().state;
            final isSamePatient =
                memoryState is MemoryLoaded &&
                memoryState.patientId == state.summary.patientId;

            if (!isSamePatient) {
              // Aktif hasta değiştiğinde önceki hastaya ait çalan sesi ve
              // saklı pozisyonları temizle.
              unawaited(
                getIt<AppAudioPlayerService>().stop(clearSavedPositions: true),
              );
            }

            context.read<MemoryBloc>().add(
              isSamePatient
                  ? RefreshMemories(
                      patientId: state.summary.patientId,
                      currentUserId: userId,
                      isPrimaryAdmin: state.isCurrentPatientAdmin,
                      silent: true,
                    )
                  : LoadMemories(
                      patientId: state.summary.patientId,
                      currentUserId: userId,
                      isPrimaryAdmin: state.isCurrentPatientAdmin,
                    ),
            );
          }
        },
        builder: (context, dashboardState) =>
            _buildScaffold(isCaregiver: true, dashboardState: dashboardState),
      );
    }

    return _buildScaffold(isCaregiver: isCaregiver, dashboardState: null);
  }

  Widget _buildScaffold({
    required bool isCaregiver,
    required DashboardState? dashboardState,
  }) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _handlePointerDown,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isCaregiver ? 'Anılar' : 'Anılarım'),
          actions: [if (isCaregiver) const ActivePatientSwitcherChip()],
        ),
        floatingActionButton: isCaregiver
            ? FeedSpeedDialFab(
                fabKey: _fabKey,
                onPostCreated: _refreshMemories,
              )
            : null,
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
            builder: (context, state) => _buildMemoryStateContent(
              state: state,
              isCaregiver: isCaregiver,
              dashboardState: dashboardState,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemoryStateContent({
    required MemoryState state,
    required bool isCaregiver,
    required DashboardState? dashboardState,
  }) {
    if (state is MemoryLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is MemoryError) {
      return AppErrorView(message: state.message, onRetry: _loadMemories);
    }

    if (state is MemoryLoaded) {
      return RefreshIndicator(
        onRefresh: () async => _refreshMemories(),
        child: state.memories.isEmpty
            ? const FeedEmptyState()
            : FeedMemoriesListView(
                state: state,
                isCaregiver: isCaregiver,
                dashboardIsAdmin: dashboardState is DashboardLoaded
                    ? dashboardState.isCurrentPatientAdmin
                    : null,
                onRefreshNeeded: _refreshMemories,
              ),
      );
    }

    return const SizedBox.shrink();
  }
}
