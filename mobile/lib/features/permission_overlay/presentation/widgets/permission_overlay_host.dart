import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_state.dart';

import '../../domain/entities/permission_guard_snapshot.dart';
import '../bloc/permission_overlay_cubit.dart';
import '../bloc/permission_overlay_state.dart';
import 'permission_overlay_screen.dart';

class PermissionOverlayHost extends StatefulWidget {
  final Widget child;

  const PermissionOverlayHost({super.key, required this.child});

  @override
  State<PermissionOverlayHost> createState() => _PermissionOverlayHostState();
}

class _PermissionOverlayHostState extends State<PermissionOverlayHost>
    with WidgetsBindingObserver {
  static const Set<String> _excludedPaths = {
    '',
    '/',
    '/splash',
    '/onboarding',
    '/login',
    '/register',
    '/patient_setup',
    '/caregiver_setup',
  };

  final PermissionOverlayCubit _cubit = getIt<PermissionOverlayCubit>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appRouter.routerDelegate.addListener(_onContextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _onContextChanged();
      }
    });
  }

  @override
  void dispose() {
    appRouter.routerDelegate.removeListener(_onContextChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cubit.recheckCurrent();
    }
  }

  @override
  Future<bool> didPopRoute() {
    if (_cubit.state.shouldShowOverlay) {
      return Future.value(true);
    }
    return super.didPopRoute();
  }

  void _onContextChanged() {
    if (!mounted) return;

    final authState = context.read<AuthBloc>().state;
    final currentPath =
        appRouter.routerDelegate.currentConfiguration.uri.path;
    final isProtectedRoute = !_excludedPaths.contains(currentPath);

    final UserPermissionRole? role;
    if (authState is AuthAuthenticated) {
      role = authState.user.role == 'patient'
          ? UserPermissionRole.patient
          : UserPermissionRole.caregiver;
    } else {
      role = null;
    }

    _cubit.evaluate(role: role, isProtectedRoute: isProtectedRoute);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) => _onContextChanged(),
      child: BlocBuilder<PermissionOverlayCubit, PermissionOverlayState>(
        bloc: _cubit,
        builder: (context, state) {
          final snapshot = state.snapshot;
          return Stack(
            children: [
              widget.child,
              if (state.shouldShowOverlay && snapshot != null)
                Positioned.fill(
                  child: PermissionOverlayScreen(
                    snapshot: snapshot,
                    isChecking: state.isChecking,
                    isRequesting: state.isRequesting,
                    onPrimaryAction: _cubit.requestCurrentPermission,
                    onRecheck: _cubit.recheckCurrent,
                    onLogout: () =>
                        context.read<AuthBloc>().add(AuthLogoutRequested()),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
