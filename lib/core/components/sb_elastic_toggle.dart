import 'package:flutter/material.dart';

/// An elastic toggle switch: tapping flips [value] through [onChanged],
/// while dragging moves the thumb after the finger and snaps to the nearest
/// side on release — a flick past 500 px/s decides the direction, otherwise
/// the 50% position does. The thumb squishes past the track edges (up to
/// half its width) and stretches slightly while animating, all over 350 ms
/// with an elastic curve.
///
/// [enabled] false dims the switch to 50% and ignores taps and drags; the
/// track color lerps between [inactiveColor] and [activeColor] with the
/// thumb. Under reduced motion state changes snap. Non-finite or
/// non-positive [width]/[height] values render as zero. Screen readers hear
/// a toggled/untoggled button labelled [semanticLabel] (default "Toggle").
class SbElasticToggle extends StatefulWidget {
  /// The current on/off state, owned by the host.
  final bool value;

  /// Called with the new state after a tap or a completed drag.
  final ValueChanged<bool> onChanged;

  /// Track color when on; defaults to green accent.
  final Color activeColor;

  /// Track color when off; defaults to grey.
  final Color inactiveColor;

  /// Width of the track; defaults to 60.
  final double width;

  /// Height of the track and thumb; defaults to 32.
  final double height;

  /// Accessibility label; defaults to `Toggle`.
  final String? semanticLabel;

  /// Disables dragging and taps.
  final bool enabled;

  const SbElasticToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = Colors.greenAccent,
    this.inactiveColor = Colors.grey,
    this.width = 60.0,
    this.height = 32.0,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbElasticToggle> createState() => _SbElasticToggleState();
}

class _SbElasticToggleState extends State<SbElasticToggle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isDragging = false;
  double _dragOffset = 0.0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      value: widget.value ? 1.0 : 0.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion && !_reduceMotion && _controller.isAnimating) {
      _controller.value = widget.value ? 1.0 : 0.0;
    }
    _reduceMotion = reduceMotion;
  }

  @override
  void didUpdateWidget(SbElasticToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && !_isDragging) {
      _animateTo(widget.value ? 1.0 : 0.0);
    }
  }

  /// Snaps instead of springing when the platform asks for reduced motion.
  void _animateTo(double target) {
    _controller.animateTo(
      target,
      duration: _reduceMotion ? Duration.zero : null,
      curve: Curves.elasticOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _isDragging = true;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    // Calculate movement percentage based on track width
    final double trackWidth =
        widget.width - widget.height; // Max travel distance
    // A track no wider than the thumb leaves no travel room; dividing by it
    // would produce Infinity/NaN and crash the controller's value setter.
    if (trackWidth <= 0) return;
    final double delta = details.delta.dx / trackWidth;

    _controller.value = (_controller.value + delta).clamp(0.0, 1.0);

    // Calculate extra stretch if pulling past boundaries
    if (_controller.value == 0.0 && details.delta.dx < 0) {
      _dragOffset += details.delta.dx;
    } else if (_controller.value == 1.0 && details.delta.dx > 0) {
      _dragOffset += details.delta.dx;
    } else {
      _dragOffset = 0.0;
    }

    setState(() {});
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() {
      _isDragging = false;
      _dragOffset = 0.0;
    });

    // Snap to nearest side based on velocity or position
    final bool shouldBeActive =
        details.velocity.pixelsPerSecond.dx > 500 ||
        (details.velocity.pixelsPerSecond.dx > -500 && _controller.value > 0.5);

    if (shouldBeActive != widget.value) {
      widget.onChanged(shouldBeActive);
    } else {
      // Animate back to current state
      _animateTo(widget.value ? 1.0 : 0.0);
    }
  }

  void _toggle() {
    if (!widget.enabled) return;
    widget.onChanged(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    // Negative/NaN track dimensions asserted inside the Containers and made
    // thumbSize negative (the thumb's borderRadius divided it further).
    final double trackHeight = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final double trackWidth = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final double padding = 2.0;
    final double thumbSize = trackHeight - (padding * 2) > 0
        ? trackHeight - (padding * 2)
        : 0.0;
    final double rawTravel = trackWidth - trackHeight;
    final double trackTravel = rawTravel < 0 ? 0.0 : rawTravel;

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
          onPanStart: widget.enabled ? _onPanStart : null,
          onPanUpdate: widget.enabled ? _onPanUpdate : null,
          onPanEnd: widget.enabled ? _onPanEnd : null,
          onPanCancel: widget.enabled
              ? () => _onPanEnd(DragEndDetails())
              : null,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              // Color interpolation
              final Color? currentColor = Color.lerp(
                widget.inactiveColor,
                widget.activeColor,
                _controller.value,
              );

              // Position calculation
              final double thumbPos = _controller.value * trackTravel;

              // Elastic deformation logic
              // When dragged past the edges, the thumb squishes and stretches
              double thumbWidth = thumbSize;
              double extraOffset = 0.0;

              if (_dragOffset < 0) {
                // Dragging left past 0
                final double stretch = (_dragOffset.abs() * 0.5).clamp(
                  0.0,
                  thumbSize * 0.5,
                );
                thumbWidth = thumbSize + stretch;
              } else if (_dragOffset > 0) {
                // Dragging right past 1
                final double stretch = (_dragOffset * 0.5).clamp(
                  0.0,
                  thumbSize * 0.5,
                );
                thumbWidth = thumbSize + stretch;
                extraOffset =
                    -stretch; // Shift left so right edge stays at cursor
              }

              // If animating quickly between states, stretch the thumb slightly
              if (!_isDragging && _controller.isAnimating) {
                final double velocity = _controller.velocity.abs();
                if (velocity > 0) {
                  // Peak stretch in the middle of the animation
                  final double stretchFactor =
                      1.0 - (2 * (_controller.value - 0.5)).abs();
                  thumbWidth = thumbSize + (stretchFactor * thumbSize * 0.4);
                  if (_controller.velocity > 0) {
                    // Moving right, grow towards left
                    extraOffset = -(thumbWidth - thumbSize) / 2;
                  } else {
                    // Moving left, grow towards right
                    extraOffset = -(thumbWidth - thumbSize) / 2;
                  }
                }
              }

              return Container(
                width: trackWidth,
                height: trackHeight,
                padding: EdgeInsets.all(padding),
                decoration: BoxDecoration(
                  color: currentColor,
                  borderRadius: BorderRadius.circular(trackHeight / 2),
                  boxShadow: [
                    BoxShadow(
                      color: (currentColor ?? Colors.black).withValues(
                        alpha: 0.3,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Thumb
                    Positioned(
                      left: thumbPos + extraOffset,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: thumbWidth,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(thumbSize / 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
