import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Dismisses the active text input keyboard whenever the user taps outside any
/// [TextFieldTapRegion] (e.g. buttons, cards, empty space) or scrolls a
/// scrollable container outside an [EditableText].
class KeyboardDismissScope extends StatelessWidget {
  final Widget child;

  const KeyboardDismissScope({super.key, required this.child});

  /// Unfocuses [FocusManager.instance.primaryFocus] only when it belongs to an
  /// active [EditableText].
  static void dismissKeyboardIfFocused() {
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus == null || primaryFocus is FocusScopeNode) return;
    final focusContext = primaryFocus.context;
    final isTextInput =
        focusContext != null &&
        (focusContext.widget is EditableText ||
            focusContext.findAncestorWidgetOfExactType<EditableText>() != null);
    if (isTextInput) {
      primaryFocus.unfocus();
    }
  }

  bool _handleUserScroll(UserScrollNotification notification) {
    if (notification.direction == ScrollDirection.idle) return false;
    final scrollContext = notification.context;
    final isInsideTextField =
        scrollContext != null &&
        (scrollContext.widget is EditableText ||
            scrollContext.findAncestorWidgetOfExactType<EditableText>() !=
                null);
    if (!isInsideTextField) {
      dismissKeyboardIfFocused();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        NotificationListener<UserScrollNotification>(
          onNotification: _handleUserScroll,
          child: child,
        ),
        Positioned(
          left: 0,
          top: 0,
          width: 0,
          height: 0,
          child: TextFieldTapRegion(
            onTapUpOutside: (_) => dismissKeyboardIfFocused(),
            child: const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
