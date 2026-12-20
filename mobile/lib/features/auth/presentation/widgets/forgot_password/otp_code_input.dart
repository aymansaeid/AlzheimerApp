import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_theme.dart';

class OtpCodeInput extends StatefulWidget {
  final int length;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;

  const OtpCodeInput({
    super.key,
    this.length = 6,
    this.enabled = true,
    this.hasError = false,
    required this.onChanged,
    this.onCompleted,
  });

  @override
  State<OtpCodeInput> createState() => _OtpCodeInputState();
}

class _OtpCodeInputState extends State<OtpCodeInput> {
  static const String _emptySentinel = '\u200B';

  late final List<String> _digits;
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _digits = List.filled(widget.length, '');
    _controllers = List.generate(
      widget.length,
      (_) => TextEditingController.fromValue(
        const TextEditingValue(
          text: _emptySentinel,
          selection: TextSelection.collapsed(offset: 1),
        ),
      ),
    );
    _focusNodes = List.generate(
      widget.length,
      (index) {
        final node = FocusNode(
          onKeyEvent: (node, event) => _handleKeyEvent(index, event),
        );
        node.addListener(() {
          if (node.hasFocus) {
            _moveCursorToEnd(index);
          }
        });
        return node;
      },
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _moveCursorToEnd(int index) {
    final controller = _controllers[index];
    final length = controller.text.length;
    controller.selection = TextSelection.collapsed(offset: length);
  }

  void _setEmpty(int index) {
    _controllers[index].value = const TextEditingValue(
      text: _emptySentinel,
      selection: TextSelection.collapsed(offset: 1),
    );
  }

  void _setDigit(int index, String digit) {
    _controllers[index].value = TextEditingValue(
      text: digit,
      selection: const TextSelection.collapsed(offset: 1),
    );
  }

  void _focusCell(int targetIndex) {
    _focusNodes[targetIndex].requestFocus();
    _moveCursorToEnd(targetIndex);
  }

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _digits[index].isEmpty &&
        index > 0) {
      _focusCell(index - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handleChanged(int index, String rawValue) {
    final digits = rawValue.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      if (_digits[index].isNotEmpty) {
        _digits[index] = '';
        _setEmpty(index);
        _emitCode();
        return;
      }

      _setEmpty(index);
      if (rawValue.isEmpty && index > 0) {
        _focusCell(index - 1);
      }
      return;
    }

    if (_digits[index].isNotEmpty && digits.length == 2) {
      final newDigit =
          digits.startsWith(_digits[index]) ? digits[1] : digits[0];
      _digits[index] = newDigit;
      _setDigit(index, newDigit);
      if (index < widget.length - 1) {
        _focusCell(index + 1);
      } else {
        _focusNodes[index].unfocus();
      }
      _emitCode();
      return;
    }

    if (digits.length > 1) {
      final startIndex = digits.length >= widget.length ? 0 : index;
      for (var i = 0; i < digits.length && startIndex + i < widget.length; i++) {
        _digits[startIndex + i] = digits[i];
        _setDigit(startIndex + i, digits[i]);
      }
      final nextIndex = (startIndex + digits.length).clamp(0, widget.length);
      if (nextIndex < widget.length) {
        _focusCell(nextIndex);
      } else {
        _focusNodes.last.unfocus();
      }
      _emitCode();
      return;
    }

    if (digits == _digits[index]) {
      _setDigit(index, digits);
      return;
    }

    _digits[index] = digits;
    _setDigit(index, digits);
    if (index < widget.length - 1) {
      _focusCell(index + 1);
    } else {
      _focusNodes[index].unfocus();
    }
    _emitCode();
  }

  void _emitCode() {
    final code = _digits.join();
    widget.onChanged(code);
    if (code.length == widget.length) {
      widget.onCompleted?.call(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: List.generate(widget.length, (index) {
        final isLast = index == widget.length - 1;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: isLast ? 0 : AppSpacing.sm),
            child: SizedBox(
              height: AppSizes.otpBoxHeight,
              child: TextField(
                controller: _controllers[index],
                focusNode: _focusNodes[index],
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                textInputAction:
                    isLast ? TextInputAction.done : TextInputAction.next,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
                onTap: () => _moveCursorToEnd(index),
                onChanged: (value) => _handleChanged(index, value),
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.zero,
                  counterText: '',
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.md,
                    borderSide: BorderSide(
                      color: widget.hasError
                          ? colorScheme.error
                          : colorScheme.outlineVariant,
                      width: widget.hasError
                          ? AppSizes.borderWidthFocused
                          : AppSizes.borderWidthThin,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.md,
                    borderSide: BorderSide(
                      color: widget.hasError
                          ? colorScheme.error
                          : colorScheme.primary,
                      width: AppSizes.borderWidthFocused,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
