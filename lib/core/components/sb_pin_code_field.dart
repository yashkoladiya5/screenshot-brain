import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

/// A PIN entry field: a row of digit-only boxes of [length] (default 4, at
/// least 1) that auto-advance on each digit, step focus back (and clear the
/// previous digit) on backspace over an empty box, and unfocus on the last.
///
/// [onChanged] reports the joined PIN on every edit; [onCompleted] fires once
/// per distinct full PIN (editing a middle digit of a completed code does not
/// re-fire it). Box widths size themselves to the available width (clamped
/// 24-50 px) so six boxes still fit a narrow phone. [enabled] false disables
/// every box without changing the layout, and changing [length] rebuilds the
/// boxes. Screen readers hear a container labelled [semanticLabel] (default
/// "N-digit PIN").
class SbPinCodeField extends StatefulWidget {
  /// Number of digit boxes; values below 1 are treated as 1. Defaults to 4.
  final int length;

  /// Called with the joined PIN on every edit.
  final ValueChanged<String> onChanged;

  /// Called once per distinct completed PIN entry.
  final ValueChanged<String>? onCompleted;

  /// Accessibility label for the group; defaults to `N-digit PIN`.
  final String? semanticLabel;

  /// Disables every box without changing the layout.
  final bool enabled;

  const SbPinCodeField({
    super.key,
    this.length = 4,
    required this.onChanged,
    this.onCompleted,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbPinCodeField> createState() => _SbPinCodeFieldState();
}

class _SbPinCodeFieldState extends State<SbPinCodeField> {
  late List<TextEditingController> _controllers;
  late List<FocusNode> _focusNodes;

  /// Last full PIN reported, so editing a middle digit of an already-complete
  /// code does not fire completion again with the same string.
  String? _completedPin;

  int get _length => widget.length < 1 ? 1 : widget.length;

  void _allocate() {
    _controllers = List.generate(_length, (index) => TextEditingController());
    _focusNodes = List.generate(_length, (index) {
      final node = FocusNode();
      node.onKeyEvent = (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            _controllers[index].text.isEmpty &&
            index > 0) {
          _focusNodes[index - 1].requestFocus();
          _controllers[index - 1].clear();
        }
        return KeyEventResult.ignored;
      };
      return node;
    });
  }

  void _disposeNodes() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
  }

  @override
  void initState() {
    super.initState();
    _allocate();
  }

  @override
  void didUpdateWidget(covariant SbPinCodeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.length != oldWidget.length) {
      // The old controllers/focus nodes were sized for the previous length;
      // keeping them left missing boxes or an out-of-range index on backspace.
      _disposeNodes();
      _allocate();
      _completedPin = null;
    }
  }

  @override
  void dispose() {
    _disposeNodes();
    super.dispose();
  }

  void _onChanged(String value, int index) {
    if (value.isNotEmpty) {
      if (index < _length - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    } else if (index > 0) {
      _focusNodes[index - 1].requestFocus();
    }

    final fullPin = _controllers.map((e) => e.text).join();
    widget.onChanged(fullPin);

    if (fullPin.length == _length && fullPin != _completedPin) {
      _completedPin = fullPin;
      widget.onCompleted?.call(fullPin);
    } else if (fullPin.length < _length) {
      _completedPin = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      container: true,
      label: widget.semanticLabel ?? '$_length-digit PIN',
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Six fixed 50px boxes plus margins overflow a 320px phone. Size
          // the boxes from the available width, keeping a usable minimum and
          // the original 50px target on wider layouts.
          const gap = SBSpacing.xs * 2;
          final available = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : _length * 58.0;
          final boxWidth = ((available - gap * _length) / _length).clamp(
            24.0,
            50.0,
          );
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(_length, (index) {
              return Container(
                width: boxWidth,
                height: 60,
                margin: const EdgeInsets.symmetric(horizontal: SBSpacing.xs),
                child: TextField(
                  controller: _controllers[index],
                  focusNode: _focusNodes[index],
                  enabled: widget.enabled,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 1,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.3,
                    ),
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(SBRadius.md),
                      borderSide: BorderSide(color: colorScheme.outlineVariant),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(SBRadius.md),
                      borderSide: BorderSide(color: colorScheme.outlineVariant),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(SBRadius.md),
                      borderSide: BorderSide(
                        color: colorScheme.primary,
                        width: 2,
                      ),
                    ),
                  ),
                  onChanged: (val) => _onChanged(val, index),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
