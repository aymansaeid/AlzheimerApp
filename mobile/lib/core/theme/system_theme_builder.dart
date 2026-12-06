import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'theme_cubit.dart';

/// Resolves [ThemeMode.system] against the current [platformBrightness] so
/// runtime and lifecycle appearance changes propagate reliably.
ThemeMode resolveEffectiveThemeMode(
  ThemeMode mode,
  Brightness platformBrightness,
) {
  return switch (mode) {
    ThemeMode.system =>
      platformBrightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    ThemeMode.light => ThemeMode.light,
    ThemeMode.dark => ThemeMode.dark,
  };
}

/// Observes platform brightness and app lifecycle changes and rebuilds with the
/// effective [ThemeMode] whenever [ThemeCubit] is in [ThemeMode.system].
class ThemeModeAppBuilder extends StatefulWidget {
  final Widget Function(BuildContext context, ThemeMode effectiveThemeMode)
  builder;

  const ThemeModeAppBuilder({super.key, required this.builder});

  @override
  State<ThemeModeAppBuilder> createState() => _ThemeModeAppBuilderState();
}

class _ThemeModeAppBuilderState extends State<ThemeModeAppBuilder>
    with WidgetsBindingObserver {
  late Brightness _platformBrightness;

  @override
  void initState() {
    super.initState();
    _platformBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _syncPlatformBrightness() {
    final next = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    if (next != _platformBrightness && mounted) {
      setState(() => _platformBrightness = next);
    }
  }

  @override
  void didChangePlatformBrightness() {
    super.didChangePlatformBrightness();
    _syncPlatformBrightness();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncPlatformBrightness();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        final effectiveThemeMode = resolveEffectiveThemeMode(
          themeMode,
          _platformBrightness,
        );
        return widget.builder(context, effectiveThemeMode);
      },
    );
  }
}
