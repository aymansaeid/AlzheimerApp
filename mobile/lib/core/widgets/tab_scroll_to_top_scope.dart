import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Notifies active scrollable tab views when the user re-taps the current tab.
class TabScrollToTopNotifier extends ChangeNotifier {
  /// Triggers registered listeners for the currently active tab.
  void notifyTabReselected() {
    notifyListeners();
  }
}

/// Exposes a [TabScrollToTopNotifier] to descendant tab branches.
class TabScrollToTopScope extends InheritedNotifier<TabScrollToTopNotifier> {
  const TabScrollToTopScope({
    super.key,
    required TabScrollToTopNotifier notifier,
    required super.child,
  }) : super(notifier: notifier);

  /// Returns the nearest [TabScrollToTopNotifier], or null if none is above.
  static TabScrollToTopNotifier? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<TabScrollToTopScope>()
        ?.notifier;
  }
}

/// Listens to [TabScrollToTopScope] and animates its [ScrollController] to top
/// when the active tab is re-selected.
class TabScrollToTopListener extends StatefulWidget {
  /// Optional external controller (e.g. when the parent screen already owns one).
  final ScrollController? controller;

  /// Builds the scrollable child using the managed [ScrollController].
  final Widget Function(BuildContext context, ScrollController controller)
  builder;

  const TabScrollToTopListener({
    super.key,
    this.controller,
    required this.builder,
  });

  @override
  State<TabScrollToTopListener> createState() => _TabScrollToTopListenerState();
}

class _TabScrollToTopListenerState extends State<TabScrollToTopListener> {
  ScrollController? _ownedController;
  TabScrollToTopNotifier? _notifier;

  ScrollController get _effectiveController =>
      widget.controller ?? (_ownedController ??= ScrollController());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextNotifier = TabScrollToTopScope.maybeOf(context);
    if (_notifier != nextNotifier) {
      _notifier?.removeListener(_handleTabReselected);
      _notifier = nextNotifier;
      _notifier?.addListener(_handleTabReselected);
    }
  }

  @override
  void didUpdateWidget(covariant TabScrollToTopListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == null && widget.controller != null) {
      _ownedController?.dispose();
      _ownedController = null;
    }
  }

  @override
  void dispose() {
    _notifier?.removeListener(_handleTabReselected);
    _notifier = null;
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  void _handleTabReselected() {
    if (!mounted || !TickerMode.valuesOf(context).enabled) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final controller = _effectiveController;
    if (!controller.hasClients || controller.offset <= 0) return;

    unawaited(
      controller.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _effectiveController);
  }
}
