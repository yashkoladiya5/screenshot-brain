import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

/// A stepper input: a pill-shaped row with decrement/increment buttons
/// flanking a digits-only text field.
///
/// Tapping a button moves the value by [step] (with a haptic tick only when
/// the value actually changes), typing a number and submitting or blurring
/// validates and clamps it into `min..max`, and unparseable input reverts to
/// the last valid value. Both buttons are exposed to screen readers as
/// enabled/disabled buttons with tap actions. Constructor asserts are
/// re-derived at runtime (release builds strip them): inverted bounds are
/// swapped, a non-positive [step] falls back to 1, and a non-finite or
/// non-positive [width] collapses the row.
class SbNumberSpinner extends StatefulWidget {
  /// The value to start at, clamped into `min..max`; defaults to `0`.
  final int initialValue;

  /// The lowest accepted value; defaults to `0`.
  final int min;

  /// The highest accepted value; defaults to `100` and must be above [min].
  final int max;

  /// How much each button tap moves the value; defaults to `1`.
  final int step;

  /// Called with the new value whenever it changes (button tap, submit or
  /// blur with a valid number).
  final ValueChanged<int> onChanged;

  /// The row's width; defaults to `140`.
  final double width;

  /// Icon color of the enabled buttons; defaults to `colorScheme.primary`.
  final Color? activeColor;

  const SbNumberSpinner({
    super.key,
    this.initialValue = 0,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    required this.onChanged,
    this.width = 140.0,
    this.activeColor,
  }) : assert(min < max, 'min must be below max'),
       assert(step > 0, 'step must be positive'),
       assert(initialValue >= min && initialValue <= max);

  @override
  State<SbNumberSpinner> createState() => _SbNumberSpinnerState();
}

class _SbNumberSpinnerState extends State<SbNumberSpinner> {
  late int _currentValue;
  late TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  // Debug asserts are stripped in release builds, so derive safe values at
  // runtime instead of trusting the constructor contract.
  int get _step => widget.step > 0 ? widget.step : 1;
  int get _lower => widget.min <= widget.max ? widget.min : widget.max;
  int get _upper => widget.min <= widget.max ? widget.max : widget.min;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.initialValue.clamp(_lower, _upper);
    _controller = TextEditingController(text: _currentValue.toString());

    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        _validateAndSubmit(_controller.text);
      }
    });
  }

  @override
  void didUpdateWidget(SbNumberSpinner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.min != oldWidget.min ||
        widget.max != oldWidget.max ||
        widget.step != oldWidget.step) {
      // New bounds can leave the current value outside the valid window and
      // make both buttons dead; clamp immediately even while editing.
      _currentValue = _currentValue.clamp(_lower, _upper);
      _controller.text = _currentValue.toString();
    } else if (widget.initialValue != oldWidget.initialValue &&
        !_focusNode.hasFocus) {
      _currentValue = widget.initialValue.clamp(_lower, _upper);
      _controller.text = _currentValue.toString();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _validateAndSubmit(String value) {
    int? parsed = int.tryParse(value);
    if (parsed != null) {
      _updateValue(parsed);
    } else {
      _controller.text = _currentValue.toString();
    }
  }

  void _updateValue(int newValue) {
    final clamped = newValue.clamp(_lower, _upper);
    if (clamped != _currentValue) {
      setState(() {
        _currentValue = clamped;
        _controller.text = clamped.toString();
      });
      widget.onChanged(_currentValue);
    } else if (newValue != clamped) {
      // Just update text if clamped
      _controller.text = clamped.toString();
    }
  }

  void _increment() {
    final before = _currentValue;
    _updateValue(_currentValue + _step);
    // Only tick when the value actually moved: the old code buzzed at the
    // min/max bounds where the update was a no-op.
    if (_currentValue != before) HapticFeedback.lightImpact();
  }

  void _decrement() {
    final before = _currentValue;
    _updateValue(_currentValue - _step);
    if (_currentValue != before) HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = widget.activeColor ?? colorScheme.primary;
    // A negative/NaN width asserts inside Container.
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;

    final bool canDecrement = _currentValue > _lower;
    final bool canIncrement = _currentValue < _upper;

    return Container(
      width: width,
      height: 48.0,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(SBRadius.full),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          // Decrement Button
          Semantics(
            button: true,
            enabled: canDecrement,
            label: 'Decrease value',
            // The visual InkWell is inside an excluded subtree; without this
            // action the announced button could not be activated.
            onTap: canDecrement ? _decrement : null,
            excludeSemantics: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: canDecrement ? _decrement : null,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(SBRadius.full),
                  bottomLeft: Radius.circular(SBRadius.full),
                ),
                child: SizedBox(
                  width: 40,
                  height: double.infinity,
                  child: Icon(
                    Icons.remove_rounded,
                    color: canDecrement
                        ? active
                        : colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                    size: 20,
                  ),
                ),
              ),
            ),
          ),

          // Divider
          Container(
            width: 1,
            height: 24,
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),

          // Text Input
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
              onSubmitted: _validateAndSubmit,
            ),
          ),

          // Divider
          Container(
            width: 1,
            height: 24,
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),

          // Increment Button
          Semantics(
            button: true,
            enabled: canIncrement,
            label: 'Increase value',
            onTap: canIncrement ? _increment : null,
            excludeSemantics: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: canIncrement ? _increment : null,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(SBRadius.full),
                  bottomRight: Radius.circular(SBRadius.full),
                ),
                child: SizedBox(
                  width: 40,
                  height: double.infinity,
                  child: Icon(
                    Icons.add_rounded,
                    color: canIncrement
                        ? active
                        : colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
