import 'package:flutter/material.dart';

/// A neomorphic toggle: an inset-style track with a raised, shadowed thumb
/// (white top-left shadow, dark bottom-right) whose center dot slides
/// left-to-right over 300 ms with an ease-in-out-cubic curve while its color
/// lerps from grey to [activeColor] and gains a glow when on.
///
/// Tapping calls [onChanged] with the inverted [value] — the host owns the
/// state — and an external [value] change animates the thumb (or snaps under
/// reduced motion). [enabled] false dims the control to 50% and ignores
/// taps. Changing [activeColor] re-targets the color tween so theme changes
/// apply on the next toggle. Non-finite or non-positive [width]/[height]
/// fall back to 80x40. Screen readers hear a toggled/untoggled button
/// labelled [semanticLabel] (default "Toggle").
class SbNeuSwitch extends StatefulWidget {
  /// The current on/off state, owned by the host.
  final bool value;

  /// Called with the new state when the switch is tapped.
  final ValueChanged<bool> onChanged;

  /// Color of the thumb's center dot when on; defaults to green.
  final Color activeColor;

  /// Fill color of the track and thumb; defaults to the classic light grey.
  final Color backgroundColor;

  /// Width of the track; defaults to 80.
  final double width;

  /// Height of the track; defaults to 40 and sets the thumb diameter.
  final double height;

  /// Accessibility label; defaults to `Toggle`.
  final String? semanticLabel;

  /// Disables taps and dims the control.
  final bool enabled;

  const SbNeuSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = Colors.green,
    this.backgroundColor = const Color(0xFFE0E5EC),
    this.width = 80.0,
    this.height = 40.0,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbNeuSwitch> createState() => _SbNeuSwitchState();
}

class _SbNeuSwitchState extends State<SbNeuSwitch>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Alignment> _alignmentAnimation;
  late Animation<Color?> _colorAnimation;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: widget.value ? 1.0 : 0.0,
    );

    _alignmentAnimation =
        AlignmentTween(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
        );

    _colorAnimation =
        ColorTween(
          begin: Colors.grey.shade400,
          end: widget.activeColor,
        ).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
        );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(SbNeuSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeColor != oldWidget.activeColor) {
      // The color tween captured the original active colour in initState;
      // rebuild it so theme changes are reflected on the next toggle.
      _colorAnimation =
          ColorTween(
            begin: Colors.grey.shade400,
            end: widget.activeColor,
          ).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
          );
    }
    if (widget.value != oldWidget.value) {
      if (_reduceMotion) {
        _controller.value = widget.value ? 1.0 : 0.0;
      } else if (widget.value) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!widget.enabled) return;
    widget.onChanged(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    // Negative/NaN track dimensions asserted inside the track Container and
    // made the thumb (`height - 8`) negative.
    final double width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 80.0;
    final double height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 40.0;
    final double thumbEdge = height - 8 > 0 ? height - 8 : 0.0;
    return Semantics(
      button: true,
      toggled: widget.value,
      enabled: widget.enabled,
      label: widget.semanticLabel ?? 'Toggle',
      onTap: widget.enabled ? _toggle : null,
      excludeSemantics: true,
      child: Opacity(
        opacity: widget.enabled ? 1 : 0.5,
        child: GestureDetector(
          onTap: widget.enabled ? _toggle : null,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Container(
                width: width,
                height: height,
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                decoration: BoxDecoration(
                  color: widget.backgroundColor,
                  borderRadius: BorderRadius.circular(height / 2),
                  // Simulating inner shadow with standard shadows or just plain track
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      offset: const Offset(2, 2),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Align(
                  alignment: _alignmentAnimation.value,
                  child: Container(
                    width: thumbEdge,
                    height: thumbEdge,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.backgroundColor,
                      // Drop shadow effect for the thumb to make it pop out
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white,
                          offset: const Offset(-3, -3),
                          blurRadius: 5,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          offset: const Offset(3, 3),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: thumbEdge * 0.4,
                        height: thumbEdge * 0.4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _colorAnimation.value,
                          boxShadow: widget.value
                              ? [
                                  BoxShadow(
                                    color: _colorAnimation.value!.withValues(
                                      alpha: 0.5,
                                    ),
                                    blurRadius: 5,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : [],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
