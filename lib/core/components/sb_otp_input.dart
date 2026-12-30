import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

/// A one-time-code input: a row of digit-only boxes of [length] that
/// auto-advance as each digit is entered, stepping focus back (and clearing
/// the previous digit) on backspace over an empty box.
///
/// [onChanged] reports the joined code on every edit; [onCompleted] fires
/// once per distinct full code (editing a middle digit of a completed code
/// does not re-fire it) and unfocuses the field. [obscure] masks each box,
/// [autofocus] (default true) focuses the first box, and [enabled] false
/// disables every box without changing the layout. A length below 1 is
/// treated as 1; changing [length] rebuilds the boxes. Screen readers hear a
/// container labelled [semanticLabel] (default "One-time code, N digits").
class SbOtpInput extends StatefulWidget {
  /// Number of digit boxes; values below 1 are treated as 1. Defaults to 6.
  final int length;

  /// Called with the full code once per distinct completed entry.
  final ValueChanged<String>? onCompleted;

  /// Called with the joined code on every edit.
  final ValueChanged<String>? onChanged;

  /// Whether the first box is focused on mount; defaults to true.
  final bool autofocus;

  /// Masks each entered digit (uses [obscureText]), for codes that should not
  /// be shoulder-surfed.
  final bool obscure;

  /// Accessibility label; defaults to `One-time code, N digits`.
  final String? semanticLabel;

  /// Disables every box without changing the layout.
  final bool enabled;

  const SbOtpInput({
    super.key,
    this.length = 6,
    this.onCompleted,
    this.onChanged,
    this.autofocus = true,
    this.obscure = false,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbOtpInput> createState() => _SbOtpInputState();
}

class _SbOtpInputState extends State<SbOtpInput> {
  late List<FocusNode> _focusNodes;
  late List<TextEditingController> _controllers;

  /// The code already reported through [SbOtpInput.onCompleted], so editing
  /// a middle digit of a full code does not fire completion again with the
  /// same string.
  String? _completedCode;

  /// At least one box always exists: a `length: 0` configuration used to
  /// build an empty list and then crash on `_focusNodes[0]` during autofocus.
  int get _length => widget.length < 1 ? 1 : widget.length;

  void _allocateNodes() {
    _focusNodes = List.generate(_length, (index) {
      final node = FocusNode();
      // Attach the key handler to the node the TextFormField actually
      // focuses. The old separate KeyboardListener nodes were never focused,
      // so backspace-on-empty never moved focus back a box.
      node.onKeyEvent = (_, event) {
        _onKeyEvent(event, index);
        return KeyEventResult.ignored;
      };
      return node;
    });
    _controllers = List.generate(_length, (index) => TextEditingController());
  }

  void _disposeNodes() {
    for (final node in _focusNodes) {
      node.dispose();
    }
    for (final controller in _controllers) {
      controller.dispose();
    }
  }

  @override
  void initState() {
    super.initState();
    _allocateNodes();

    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // length: 0 allocates no nodes and `_focusNodes[0]` threw a
        // RangeError on the first frame after mount.
        if (_focusNodes.isEmpty) return;
        FocusScope.of(context).requestFocus(_focusNodes[0]);
      });
    }
  }

  @override
  void didUpdateWidget(covariant SbOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.length != oldWidget.length) {
      _disposeNodes();
      _allocateNodes();
      _completedCode = null;
    }
  }

  @override
  void dispose() {
    _disposeNodes();
    super.dispose();
  }

  void _onChanged(String value, int index) {
    // Collect full string
    final currentCode = _controllers.map((c) => c.text).join();
    widget.onChanged?.call(currentCode);

    // Auto-advance
    if (value.isNotEmpty && index < _length - 1) {
      _focusNodes[index].unfocus();
      FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
    }

    // Trigger completion once per distinct full code, not on every edit of a
    // code that was already complete.
    if (currentCode.length == _length && currentCode != _completedCode) {
      _completedCode = currentCode;
      widget.onCompleted?.call(currentCode);
      _focusNodes[index].unfocus();
    } else if (currentCode.length < _length) {
      _completedCode = null;
    }
  }

  /// Clears every box and returns focus to the first, for a "resend code"
  /// flow that must not leave a stale digit behind.
  void clear() {
    for (final controller in _controllers) {
      controller.clear();
    }
    _completedCode = null;
    widget.onChanged?.call('');
    if (mounted) FocusScope.of(context).requestFocus(_focusNodes.first);
  }

  void _onKeyEvent(KeyEvent event, int index) {
    // Handle backspace when empty
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index].unfocus();
      FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
      _controllers[index - 1].clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      container: true,
      label: widget.semanticLabel ?? 'One-time code, $_length digits',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(_length, (index) {
          return Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: TextFormField(
                controller: _controllers[index],
                focusNode: _focusNodes[index],
                autofocus: widget.autofocus && index == 0,
                enabled: widget.enabled,
                textAlign: TextAlign.center,
                obscureText: widget.obscure,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(1),
                ],
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                textInputAction: index == _length - 1
                    ? TextInputAction.done
                    : TextInputAction.next,
                decoration: InputDecoration(
                  counterText: "",
                  filled: true,
                  fillColor: colorScheme.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: SBSpacing.lg,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SBRadius.md),
                    borderSide: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SBRadius.md),
                    borderSide: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SBRadius.md),
                    borderSide: BorderSide(
                      color: colorScheme.primary,
                      width: 2.0,
                    ),
                  ),
                ),
                onChanged: (value) => _onChanged(value, index),
              ),
            ),
          );
        }),
      ),
    );
  }
}
