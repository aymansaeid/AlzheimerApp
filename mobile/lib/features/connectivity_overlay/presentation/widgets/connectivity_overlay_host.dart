import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/di/injection.dart';

import '../bloc/connectivity_overlay_cubit.dart';
import '../bloc/connectivity_overlay_state.dart';
import 'connectivity_overlay_screen.dart';

class ConnectivityOverlayHost extends StatefulWidget {
  final Widget child;

  const ConnectivityOverlayHost({super.key, required this.child});

  @override
  State<ConnectivityOverlayHost> createState() =>
      _ConnectivityOverlayHostState();
}

class _ConnectivityOverlayHostState extends State<ConnectivityOverlayHost>
    with WidgetsBindingObserver {
  final ConnectivityOverlayCubit _cubit = getIt<ConnectivityOverlayCubit>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _cubit.onAppResumed();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _cubit.onAppBackgrounded();
    }
  }

  @override
  Future<bool> didPopRoute() {
    if (_cubit.state.isOffline) {
      return Future.value(true);
    }
    return super.didPopRoute();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityOverlayCubit, ConnectivityOverlayState>(
      bloc: _cubit,
      builder: (context, state) {
        return Scaffold(
          body: Stack(
            children: [
              widget.child,
              if (state.isOffline)
                Positioned.fill(
                  child: ConnectivityOverlayScreen(
                    isChecking: state.isChecking,
                    onRetry: _cubit.recheck,
                    onOpenSettings: _cubit.openNetworkSettings,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
