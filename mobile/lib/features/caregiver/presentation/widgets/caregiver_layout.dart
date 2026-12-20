import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/services/app_audio_player_service.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:mobile/features/care_network/presentation/bloc/care_network_bloc.dart';
import 'package:mobile/features/care_network/presentation/bloc/care_network_event.dart';
import 'package:mobile/features/care_network/presentation/bloc/care_network_state.dart';
import 'package:mobile/features/caregiver/domain/entities/followed_patient.dart';
import 'package:mobile/features/caregiver/presentation/bloc/dashboard_bloc.dart';
import 'package:mobile/features/map_viewer/domain/repositories/i_tracking_repository.dart';
import 'package:mobile/features/map_viewer/presentation/bloc/tracker_map_bloc.dart';
import 'package:mobile/features/map_viewer/presentation/bloc/tracker_map_event.dart';
import 'package:mobile/features/map_viewer/presentation/bloc/tracker_map_state.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_bloc.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_event.dart';
import 'package:mobile/features/memory_content/features/feed/presentation/bloc/memory_bloc.dart';
import 'package:mobile/features/memory_content/features/feed/presentation/bloc/memory_event.dart';
import 'package:mobile/features/notifications/data/datasources/network_sync_flag_storage.dart';
import 'package:mobile/features/notifications/domain/entities/notification_payload.dart';
import 'package:mobile/features/notifications/service/notification_service.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/tab_scroll_to_top_scope.dart';

class CaregiverLayout extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const CaregiverLayout({super.key, required this.navigationShell});

  @override
  State<CaregiverLayout> createState() => _CaregiverLayoutState();
}

class _CaregiverLayoutState extends State<CaregiverLayout>
    with WidgetsBindingObserver {
  StreamSubscription<NotificationPayload>? _tapSubscription;
  StreamSubscription<NotificationPayload>? _careTeamSubscription;
  final TabScrollToTopNotifier _tabScrollNotifier = TabScrollToTopNotifier();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final notificationService = getIt<NotificationService>();
    _tapSubscription = notificationService.onNotificationTap.listen(
      _handleNotificationTap,
    );
    _careTeamSubscription = notificationService.onCareTeamEvent.listen(
      _handleCareTeamEvent,
    );
  }

  bool _isRealtimeTab(int index) => index == 0 || index == 2;

  @override
  void dispose() {
    unawaited(getIt<ITrackingRepository>().disconnectRealtime());
    _tapSubscription?.cancel();
    _careTeamSubscription?.cancel();
    _tabScrollNotifier.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _handleNotificationTap(NotificationPayload payload) {
    if (!mounted) return;

    switch (payload.actionType) {
      case NotificationActionType.safeZoneExit:
      case NotificationActionType.safeZoneReturn:
      case NotificationActionType.locationLost:
      case NotificationActionType.locationRestored:
      case NotificationActionType.emergencySos:
        final mapBloc = context.read<TrackerMapBloc>();
        if (mapBloc.state.status == TrackerMapStatus.initial) {
          mapBloc.add(TrackerMapStarted(initialPatientId: payload.patientId));
        } else {
          mapBloc.add(
            TrackerMapRefreshRequested(selectPatientId: payload.patientId),
          );
        }
        final dashState = context.read<DashboardBloc>().state;
        final activeId =
            payload.patientId ??
            (dashState is DashboardLoaded ? dashState.summary.patientId : null);
        if (activeId != null && activeId.isNotEmpty) {
          context.read<DashboardBloc>().add(
            LoadDashboard(activeId, silent: true),
          );
        }

      case NotificationActionType.medicationMissed:
        final dashBloc = context.read<DashboardBloc>();
        final dashState = dashBloc.state;
        final targetPatientId =
            payload.patientId ??
            (dashState is DashboardLoaded ? dashState.summary.patientId : null);
        if (targetPatientId != null && targetPatientId.isNotEmpty) {
          if (dashState is DashboardLoaded &&
              dashState.summary.patientId != targetPatientId) {
            dashBloc.add(SelectPatient(targetPatientId));
          } else if (dashState is DashboardInitial ||
              dashState is DashboardError) {
            dashBloc.add(LoadDashboard(targetPatientId));
          }
          context.read<MedicineBloc>().add(
            LoadDailyMedicinesEvent(
              targetPatientId,
              DateTime.now(),
              loadMedicinesList: true,
            ),
          );
        }

      case NotificationActionType.careTeamJoined:
        final cnBloc = context.read<CareNetworkBloc>();
        if (cnBloc.state is CareNetworkLoaded && payload.patientId != null) {
          cnBloc.add(RefreshPatientTeam(payload.patientId!));
        } else {
          final dashState = context.read<DashboardBloc>().state;
          if (dashState is DashboardLoaded) {
            final authState = context.read<AuthBloc>().state;
            final currentUserId = authState is AuthAuthenticated
                ? authState.user.id
                : '';
            cnBloc.add(
              FetchCareNetwork(currentUserId, patients: dashState.patients),
            );
          }
        }

      case NotificationActionType.roleUpdated:
        context.read<DashboardBloc>().add(const RefreshFollowedPatients());

      case NotificationActionType.careTeamRemoved:
      case NotificationActionType.medicationReminder:
      case NotificationActionType.networkUpdated:
      case NotificationActionType.unknown:
        break;
    }
  }

  void _handleCareTeamEvent(NotificationPayload payload) {
    if (!mounted) return;

    if (payload.actionType == NotificationActionType.careTeamJoined) {
      final cnBloc = context.read<CareNetworkBloc>();
      if (cnBloc.state is CareNetworkLoaded && payload.patientId != null) {
        cnBloc.add(RefreshPatientTeam(payload.patientId!));
      }
      return;
    }

    if (payload.actionType == NotificationActionType.roleUpdated) {
      final cnBloc = context.read<CareNetworkBloc>();
      if (cnBloc.state is CareNetworkLoaded && payload.patientId != null) {
        cnBloc.add(RefreshPatientTeam(payload.patientId!));
      }
      return;
    }

    if (payload.actionType == NotificationActionType.networkUpdated) {
      final cnBloc = context.read<CareNetworkBloc>();
      final cnState = cnBloc.state;
      if (cnState is CareNetworkLoaded) {
        if (payload.patientId != null && payload.patientId!.isNotEmpty) {
          cnBloc.add(RefreshPatientTeam(payload.patientId!));
        } else {
          final authState = context.read<AuthBloc>().state;
          final currentUserId = authState is AuthAuthenticated
              ? authState.user.id
              : '';
          cnBloc.add(
            FetchCareNetwork(currentUserId, patients: cnState.patients),
          );
        }
      }
      return;
    }

    if (payload.actionType == NotificationActionType.careTeamRemoved) {
      final mapBloc = context.read<TrackerMapBloc>();
      if (widget.navigationShell.currentIndex == 2 &&
          mapBloc.state.status != TrackerMapStatus.initial) {
        mapBloc.add(const TrackerMapRefreshRequested());
      }

      final removedPatientId = payload.patientId;
      if (removedPatientId == null || removedPatientId.isEmpty) return;

      final cnBloc = context.read<CareNetworkBloc>();
      final cnState = cnBloc.state;
      if (cnState is CareNetworkLoaded) {
        final remainingPatients = cnState.patients
            .where((p) => p.patientId != removedPatientId)
            .toList();
        final authState = context.read<AuthBloc>().state;
        final currentUserId = authState is AuthAuthenticated
            ? authState.user.id
            : '';
        cnBloc.add(
          FetchCareNetwork(currentUserId, patients: remainingPatients),
        );
      }

      final uri = appRouter.routerDelegate.currentConfiguration.uri;
      final queryPatientId = uri.queryParameters['patientId'];
      final dashState = context.read<DashboardBloc>().state;
      final activePatientId = dashState is DashboardLoaded
          ? dashState.summary.patientId
          : null;
      final path = uri.path;
      final isViewingPatientScopedScreen =
          path.startsWith('/caregiver/map') ||
          path.startsWith('/caregiver/medications') ||
          path.startsWith('/caregiver/notifications') ||
          path.startsWith('/caregiver/memory');

      if (queryPatientId == removedPatientId ||
          (isViewingPatientScopedScreen &&
              activePatientId == removedPatientId)) {
        appRouter.go('/caregiver/dashboard');
      }
    }
  }

  @override
  void didUpdateWidget(covariant CaregiverLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIndex = oldWidget.navigationShell.currentIndex;
    final newIndex = widget.navigationShell.currentIndex;
    if (oldIndex == newIndex) return;

    // IndexedStack sekme değişiminde widget'lar dispose olmadığı için
    // başka bir sekmeye geçildiğinde çalan sesi anında duraklat.
    unawaited(getIt<AppAudioPlayerService>().pause());

    final dashBloc = context.read<DashboardBloc>();
    if (oldIndex == 0 && newIndex != 0) {
      dashBloc.add(const SetDashboardRealtimeActive(false));
    } else if (oldIndex != 0 && newIndex == 0) {
      dashBloc.add(const SetDashboardRealtimeActive(true));
    }

    if (_isRealtimeTab(oldIndex) && !_isRealtimeTab(newIndex)) {
      unawaited(getIt<ITrackingRepository>().disconnectRealtime());
    }

    final mapBloc = context.read<TrackerMapBloc>();
    if (oldIndex == 2 && newIndex != 2) {
      mapBloc.add(const FollowerLocationTrackingStopped());
    } else if (oldIndex != 2 &&
        newIndex == 2 &&
        mapBloc.state.status != TrackerMapStatus.initial) {
      mapBloc.add(const FollowerLocationTrackingRequested());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      context.read<DashboardBloc>().add(
        const SetDashboardRealtimeActive(false),
      );
      unawaited(getIt<ITrackingRepository>().disconnectRealtime());
      context.read<TrackerMapBloc>().add(
        const FollowerLocationTrackingStopped(),
      );
      return;
    }

    if (state != AppLifecycleState.resumed) return;

    final currentIndex = widget.navigationShell.currentIndex;
    final dashBloc = context.read<DashboardBloc>();
    unawaited(_consumeBackgroundNetworkSync());
    if (currentIndex == 0) {
      dashBloc.add(const SetDashboardRealtimeActive(true));
      dashBloc.add(
        const RefreshDashboardIfStale(refreshPatientsIfFresh: true),
      );
    } else if (currentIndex == 2) {
      dashBloc.add(const SetDashboardRealtimeActive(false));
      dashBloc.add(const RefreshFollowedPatients());
      final mapBloc = context.read<TrackerMapBloc>();
      if (mapBloc.state.status != TrackerMapStatus.initial) {
        mapBloc.add(const TrackerMapRefreshRequested());
        mapBloc.add(const FollowerLocationTrackingRequested());
      }
    } else {
      dashBloc.add(const SetDashboardRealtimeActive(false));
      dashBloc.add(const RefreshFollowedPatients());
      if (currentIndex == 3) {
        _refreshMemoriesIfStale();
      }
    }
  }

  Future<void> _consumeBackgroundNetworkSync() async {
    final pending = await NetworkSyncFlagStorage.consumePending();
    if (!mounted || !pending.hasPending) return;

    context.read<DashboardBloc>().add(const RefreshFollowedPatients());
    final cnBloc = context.read<CareNetworkBloc>();
    final cnState = cnBloc.state;
    if (cnState is CareNetworkLoaded) {
      if (pending.patientIds.isNotEmpty) {
        for (final patientId in pending.patientIds) {
          cnBloc.add(RefreshPatientTeam(patientId));
        }
      } else {
        final authState = context.read<AuthBloc>().state;
        final currentUserId = authState is AuthAuthenticated
            ? authState.user.id
            : '';
        cnBloc.add(
          FetchCareNetwork(currentUserId, patients: cnState.patients),
        );
      }
    }
  }

  void _refreshMemoriesIfStale() {
    final dashboardState = context.read<DashboardBloc>().state;
    if (dashboardState is! DashboardLoaded) return;

    final patientId = dashboardState.summary.patientId;
    if (patientId.isEmpty) return;

    final authState = context.read<AuthBloc>().state;
    final currentUserId = authState is AuthAuthenticated
        ? authState.user.id
        : '';

    context.read<MemoryBloc>().add(
      RefreshMemoriesIfStale(
        patientId: patientId,
        currentUserId: currentUserId,
        isPrimaryAdmin: dashboardState.isCurrentPatientAdmin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoggingOut = context.select<AuthBloc, bool>(
      (bloc) =>
          bloc.state is AuthAuthenticated &&
          (bloc.state as AuthAuthenticated).isLoggingOut,
    );

    return BlocListener<DashboardBloc, DashboardState>(
      listener: (context, state) {
        if (isLoggingOut) return;
        if (state is DashboardEmptyPatients) {
          context.go('/caregiver_setup');
        }
      },
      child: Scaffold(
        body: TabScrollToTopScope(
          notifier: _tabScrollNotifier,
          child: widget.navigationShell,
        ),
        bottomNavigationBar: AppBottomNavBar(
          currentIndex: widget.navigationShell.currentIndex,
          isEnabled: !isLoggingOut,
          items: const [
            AppNavItem(icon: Icons.dashboard_rounded, label: 'Özet'),
            AppNavItem(icon: Icons.medication_rounded, label: 'İlaçlar'),
            AppNavItem(icon: Icons.map_rounded, label: 'Konum'),
            AppNavItem(icon: Icons.photo_album_rounded, label: 'Anılar'),
            AppNavItem(icon: Icons.people_rounded, label: 'Ağım'),
            AppNavItem(icon: Icons.person, label: 'Profil'),
          ],
          onTap: (index) {
            if (isLoggingOut) return;
            final wasAlreadyOnTab =
                index == widget.navigationShell.currentIndex;
            widget.navigationShell.goBranch(
              index,
              initialLocation: wasAlreadyOnTab,
            );
            if (wasAlreadyOnTab && ModalRoute.of(context)?.isCurrent == true) {
              _tabScrollNotifier.notifyTabReselected();
            }

            if (index == 0) {
              context.read<DashboardBloc>().add(
                const RefreshDashboardIfStale(),
              );
            } else if (index == 1 && !wasAlreadyOnTab) {
              String? patientId;
              final dashboardState = context.read<DashboardBloc>().state;
              if (dashboardState is DashboardLoaded) {
                patientId = dashboardState.summary.patientId;
              }
              context.read<MedicineBloc>().add(
                LoadDailyMedicinesEvent(patientId ?? '', DateTime.now()),
              );
            } else if (index == 2) {
              final mapBloc = context.read<TrackerMapBloc>();
              if (mapBloc.state.status == TrackerMapStatus.initial) {
                mapBloc.add(const TrackerMapStarted());
              } else if (!wasAlreadyOnTab) {
                mapBloc.add(const TrackerMapRefreshRequested());
              }
            } else if (index == 3) {
              _refreshMemoriesIfStale();
            } else if (index == 4 && !wasAlreadyOnTab) {
              final authState = context.read<AuthBloc>().state;
              final currentUserId = authState is AuthAuthenticated
                  ? authState.user.id
                  : '';
              final dashboardState = context.read<DashboardBloc>().state;
              List<FollowedPatient> patients = [];
              if (dashboardState is DashboardLoaded) {
                patients = dashboardState.patients;
              } else if (dashboardState is DashboardLoading) {
                patients = dashboardState.patients ?? [];
              } else if (dashboardState is DashboardError) {
                patients = dashboardState.patients ?? [];
              }
              context.read<CareNetworkBloc>().add(
                FetchCareNetwork(currentUserId, patients: patients),
              );
            }
          },
        ),
      ),
    );
  }
}
