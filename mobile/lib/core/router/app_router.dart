import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/memory_content/features/create_audio_post/presentation/pages/record_audio_screen.dart';
import '../../features/memory_content/features/create_text_post/presentation/pages/create_post_screen.dart';
import '../../features/memory_content/features/feed/domain/entities/memory_content.dart';
import '../../features/memory_content/features/feed/presentation/pages/feed_screen.dart';
import 'audio_route_observer.dart';
import 'go_router_refresh_stream.dart';
import '../../features/auth/presentation/pages/login_screen.dart';
import '../../features/auth/presentation/pages/register_screen.dart';
import '../../features/auth/presentation/pages/splash_screen.dart';
import '../../features/profile/presentation/pages/profile_screen.dart';
import '../../features/caregiver/presentation/pages/caregiver_dashboard_screen.dart';
import '../../features/caregiver/presentation/widgets/caregiver_layout.dart';
import '../../features/patient/presentation/bloc/patient_dashboard_bloc.dart';
import '../../features/patient/presentation/pages/patient_dashboard_screen.dart';
import '../../features/patient/presentation/widgets/patient_layout.dart';
import '../../features/care_network/presentation/pages/care_network_screen.dart';
import '../../features/care_network/presentation/pages/user_detail_screen.dart';
import '../../features/medication/domain/entities/medicine_log.dart';
import '../../features/medication/presentation/pages/medicine_list_screen.dart';
import '../../features/medication/presentation/pages/medicine_detail_screen.dart';
import '../../features/medication/presentation/pages/medicine_form_screen.dart';
import '../../features/medication/presentation/bloc/medicine_bloc.dart';
import '../../features/medication/presentation/bloc/medicine_event.dart';
import '../../features/memory_content/features/feed/presentation/bloc/memory_bloc.dart';
import '../../features/caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../features/onboarding/domain/repositories/app_onboarding_repository.dart';
import '../../features/onboarding/presentation/pages/app_onboarding_screen.dart';
import '../../features/onboarding/presentation/pages/patient_setup_screen.dart';
import '../../features/onboarding/presentation/pages/caregiver_setup_screen.dart';
import '../di/injection.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/care_network/presentation/bloc/care_network_bloc.dart';
import '../../features/map_viewer/presentation/bloc/tracker_map_bloc.dart';
import '../../features/map_viewer/presentation/pages/tracker_map_page.dart';
import '../../features/notifications/presentation/pages/notifications_screen.dart';
import '../../features/notifications/service/notification_service.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  // Sayfa (PageRoute) geçişlerinde çalan ses kaydını otomatik duraklatır.
  observers: [AudioRouteObserver()],
  refreshListenable: GoRouterRefreshStream(getIt<AuthBloc>().stream),
  redirect: (context, state) {
    final authState = getIt<AuthBloc>().state;
    final currentLocation = state.matchedLocation;
    final isAtAuthPage =
        currentLocation == '/login' || currentLocation == '/register';

    // While logging out, keep the user on the current screen until
    // AuthUnauthenticated is emitted instead of flashing /splash.
    if (authState is AuthAuthenticated && authState.isLoggingOut) {
      return null;
    }

    // 1. While controling (AuthInitial, AuthLoading, AuthStartupError)
    // Token is being checked or state of token is getting from backend
    // User must be in the /splash screen
    if (authState is AuthInitial ||
        authState is AuthLoading ||
        authState is AuthStartupError) {
      return (currentLocation == '/splash' ||
              isAtAuthPage ||
              currentLocation == '/onboarding')
          ? null
          : '/splash';
    }

    // 2. The login failed or getted an error
    // (AuthError or AuthUnauthenticated)
    if (authState is AuthUnauthenticated || authState is AuthError) {
      final hasSeenOnboarding =
          getIt<AppOnboardingRepository>().isOnboardingCompletedSync;
      if (!hasSeenOnboarding) {
        return currentLocation == '/onboarding' ? null : '/onboarding';
      }
      if (currentLocation == '/onboarding') {
        return '/login';
      }
      // is it already at the login page? If yes, do not redirect
      // if not redirect to the login page
      return isAtAuthPage ? null : '/login';
    }

    // 3. The token is valid and user is authenticated
    if (authState is AuthAuthenticated) {
      // if the user is in the login or register page, or splash page,
      // redirect to the appropriate dashboard based on the user's role
      final shouldRedirectToHome =
          isAtAuthPage ||
          currentLocation == '/onboarding' ||
          currentLocation == '/splash' ||
          currentLocation == '/';

      if (shouldRedirectToHome) {
        if (authState.isSetupComplete) {
          final pendingRoute = getIt<NotificationService>()
              .consumePendingRouteIfCompatible(authState);
          if (pendingRoute != null) {
            return pendingRoute;
          }
        }
        if (authState.user.role == 'patient') {
          return authState.isSetupComplete ? '/patient/home' : '/patient_setup';
        } else {
          return authState.isSetupComplete
              ? '/caregiver/dashboard'
              : '/caregiver_setup';
        }
      }
    }

    // 4. If none of the above conditions are met, do not redirect
    return null;
  },
  routes: [
    GoRoute(
      path: '/splash',
      name: 'splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      name: 'app_onboarding',
      builder: (context, state) => const AppOnboardingScreen(),
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      name: 'register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/patient_setup',
      name: 'patient_setup',
      builder: (context, state) => const PatientSetupScreen(),
    ),
    GoRoute(
      path: '/caregiver_setup',
      name: 'caregiver_setup',
      builder: (context, state) => const CaregiverSetupScreen(),
    ),
    GoRoute(
      path: '/caregiver/notifications',
      name: 'caregiver_notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final patientId = state.uri.queryParameters['patientId'] ?? '';
        final patientName = state.uri.queryParameters['patientName'];
        final isPrimaryAdmin =
            state.uri.queryParameters['isPrimaryAdmin'] == 'true';
        return NotificationsScreen(
          patientId: patientId,
          patientName: patientName,
          isPrimaryAdmin: isPrimaryAdmin,
        );
      },
    ),
    GoRoute(
      path: '/caregiver/notifications/medication-detail/:id',
      name: 'notification_medication_detail',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        final patientId = state.uri.queryParameters['patientId'] ?? '';
        // Push bildiriminden açıldığında query parametresi gelmeyebilir;
        // null bırakılarak DashboardBloc üzerinden yetki okunmasına izin verilir.
        final isPrimaryAdmin = state.uri.queryParameters.containsKey(
          'isPrimaryAdmin',
        )
            ? state.uri.queryParameters['isPrimaryAdmin'] == 'true'
            : null;
        final fallbackPrevDay =
            state.uri.queryParameters['fallbackPrevDay'] == 'true';
        final dateStr = state.uri.queryParameters['date'];
        final initialLog = state.extra is MedicineLog
            ? state.extra as MedicineLog
            : null;
        final targetDate =
            initialLog?.scheduledAt.toLocal() ??
            (dateStr != null ? DateTime.tryParse(dateStr) : null) ??
            DateTime.now();

        return BlocProvider(
          create: (_) => getIt<MedicineBloc>()
            ..add(
              LoadDailyMedicinesEvent(
                patientId,
                targetDate,
                loadMedicinesList: true,
              ),
            ),
          child: MedicineDetailScreen(
            medicationId: id,
            initialMedicationLog: initialLog,
            isPrimaryAdminOverride: isPrimaryAdmin,
            patientIdOverride: patientId,
            useRootFormRoute: true,
            fallbackPrevDay: fallbackPrevDay,
          ),
        );
      },
    ),
    GoRoute(
      path: '/caregiver/notifications/medication-form',
      name: 'notification_medication_form',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final id = state.uri.queryParameters['id'];
        final patientId = state.uri.queryParameters['patientId'] ?? '';
        final existingBloc = state.extra is MedicineBloc
            ? state.extra as MedicineBloc
            : null;

        if (existingBloc != null) {
          return BlocProvider.value(
            value: existingBloc,
            child: MedicineFormScreen(medicationId: id, patientId: patientId),
          );
        }

        return BlocProvider(
          create: (_) => getIt<MedicineBloc>(),
          child: MedicineFormScreen(medicationId: id, patientId: patientId),
        );
      },
    ),
    GoRoute(
      path: '/user/:id',
      name: 'user_detail',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        final patientId = state.uri.queryParameters['patientId'];
        return UserDetailScreen(userId: id, patientId: patientId);
      },
    ),

    // Patient StatefulShellRoute
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                getIt<PatientDashboardBloc>()
                  ..add(const LoadPatientDashboardEvent()),
          ),
          BlocProvider(create: (_) => getIt<MedicineBloc>()),
          BlocProvider(create: (_) => getIt<MemoryBloc>()),
        ],
        child: PatientLayout(navigationShell: navigationShell),
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/patient/home',
              name: 'patient_home',
              builder: (context, state) => const PatientDashboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/patient/medications',
              name: 'patient_medications',
              builder: (context, state) => const MedicineListScreen(),
              routes: [
                GoRoute(
                  path: 'detail/:id',
                  name: 'patient_medication_detail',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) => _buildShellMedicationDetail(
                    context,
                    state,
                    isCaregiver: false,
                  ),
                ),
                GoRoute(
                  path: 'form',
                  name: 'patient_medication_form',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final id = state.uri.queryParameters['id'];
                    final authState = context.read<AuthBloc>().state;
                    final patientId = authState is AuthAuthenticated
                        ? authState.user.id
                        : '';
                    return BlocProvider(
                      create: (_) => getIt<MedicineBloc>(),
                      child: MedicineFormScreen(
                        medicationId: id,
                        patientId: patientId,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/patient/memory',
              name: 'patient_memory',
              builder: (context, state) => FeedScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/patient_profile',
              name: 'patient_profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
    // Caregiver StatefulShellRoute
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MultiBlocProvider(
          providers: [
            BlocProvider(
              // key is needed to prevent bloc from being recreated when switching between branches
              key: ValueKey('medicineBloc'),
              create: (_) => getIt<MedicineBloc>(),
            ),
            BlocProvider(
              key: ValueKey('memoryBloc'),
              create: (_) => getIt<MemoryBloc>(),
            ),
            BlocProvider(
              create: (_) =>
                  getIt<DashboardBloc>()..add(const LoadDashboard(null)),
            ),
            BlocProvider(
              key: const ValueKey('trackerMapBloc'),
              create: (_) => getIt<TrackerMapBloc>(),
            ),
            BlocProvider(create: (_) => getIt<CareNetworkBloc>()),
          ],
          child: CaregiverLayout(navigationShell: navigationShell),
        );
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/caregiver/dashboard',
              name: 'caregiver_dashboard',
              builder: (context, state) => CaregiverDashboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/caregiver/medications',
              name: 'caregiver_medications',
              builder: (context, state) {
                final dateStr = state.uri.queryParameters['date'];
                final patientId = state.uri.queryParameters['patientId'];
                final parsedDate = dateStr != null
                    ? DateTime.tryParse(dateStr)
                    : null;
                return MedicineListScreen(
                  initialDate: parsedDate,
                  initialPatientId: patientId,
                );
              },
              routes: [
                GoRoute(
                  path: 'detail/:id',
                  name: 'caregiver_medication_detail',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) => _buildShellMedicationDetail(
                    context,
                    state,
                    isCaregiver: true,
                  ),
                ),
                GoRoute(
                  path: 'form',
                  name: 'caregiver_medication_form',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final id = state.uri.queryParameters['id'];
                    final patientId =
                        state.uri.queryParameters['patientId'] ?? '';
                    return BlocProvider(
                      create: (_) => getIt<MedicineBloc>(),
                      child: MedicineFormScreen(
                        medicationId: id,
                        patientId: patientId,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
        // MAP SCREEN
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/caregiver/map',
              name: 'caregiver_map',
              builder: (context, state) {
                final patientId = state.uri.queryParameters['patientId'];
                return TrackerMapPage(initialPatientId: patientId);
              },
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/caregiver/memory',
              name: 'caregiver_memory',
              builder: (context, state) => FeedScreen(),
              routes: [
                // Feed üzerinde açılan Metin/Görsel paylaşım ekranı
                GoRoute(
                  path: 'create-post',
                  name: 'create-post',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final patientId = state.uri.queryParameters['patientId'];
                    final memoryToEdit = state.extra is MemoryContent
                        ? state.extra as MemoryContent
                        : null;
                    return CreatePostScreen(
                      patientId: patientId,
                      memoryToEdit: memoryToEdit,
                    );
                  },
                ),
                // Feed üzerinde açılan ses kayıt ekranı
                GoRoute(
                  path: 'record-audio',
                  name: 'record-audio',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final patientId = state.uri.queryParameters['patientId'];
                    return RecordAudioScreen(patientId: patientId);
                  },
                ),
              ],
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/caregiver/network',
              name: 'caregiver_network',
              builder: (context, state) => const CareNetworkScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/caregiver_profile',
              name: 'caregiver_profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

Widget _buildShellMedicationDetail(
  BuildContext context,
  GoRouterState state, {
  required bool isCaregiver,
}) {
  final id = state.pathParameters['id']!;
  final patientIdParam = state.uri.queryParameters['patientId'] ?? '';
  final isPrimaryAdmin = state.uri.queryParameters.containsKey('isPrimaryAdmin')
      ? state.uri.queryParameters['isPrimaryAdmin'] == 'true'
      : null;

  final args = state.extra is MedicineDetailRouteArgs
      ? state.extra as MedicineDetailRouteArgs
      : null;
  final initialLog =
      args?.initialLog ??
      (state.extra is MedicineLog ? state.extra as MedicineLog : null);
  final existingBloc =
      args?.bloc ??
      (state.extra is MedicineBloc ? state.extra as MedicineBloc : null);

  final screen = MedicineDetailScreen(
    medicationId: id,
    initialMedicationLog: initialLog,
    isPrimaryAdminOverride: isPrimaryAdmin,
    patientIdOverride: patientIdParam.isNotEmpty ? patientIdParam : null,
  );

  if (existingBloc != null) {
    return BlocProvider.value(value: existingBloc, child: screen);
  }

  String resolvedPatientId = patientIdParam;
  if (!isCaregiver && resolvedPatientId.isEmpty) {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      resolvedPatientId = authState.user.id;
    }
  }
  final dateStr = state.uri.queryParameters['date'];
  final targetDate =
      initialLog?.scheduledAt.toLocal() ??
      (dateStr != null ? DateTime.tryParse(dateStr) : null) ??
      DateTime.now();

  return BlocProvider(
    create: (_) => getIt<MedicineBloc>()
      ..add(
        LoadDailyMedicinesEvent(
          resolvedPatientId,
          targetDate,
          loadMedicinesList: true,
        ),
      ),
    child: screen,
  );
}
