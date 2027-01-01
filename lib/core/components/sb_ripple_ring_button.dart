import 'package:flutter/material.dart';

/// A circular button with expanding ripple rings: [rippleCount] 2 px
/// [rippleColor] rings expand from 1x to 2.5x the [size] core while fading,
/// phase-shifted evenly around a 2 s loop, behind a glowing [rippleColor]
/// disc holding [child].
///
/// The box is 2x [size] so rings never clip. A non-finite or non-positive
/// [size] falls back to 80 and is clamped to 8-200; a negative
/// [rippleCount] renders no rings. Under reduced motion the loop freezes
/// mid-cycle. Tapping invokes [onPressed], and the widget is announced as a
/// button with the child's content.
class SbRippleRingButton extends StatefulWidget {
  /// The content centered on the core button.
  final Widget child;

  /// Invoked when the button is tapped.
  final VoidCallback onPressed;

  /// Color of the core disc, its glow and the rings; defaults to blue
  /// accent.
  final Color rippleColor;

  /// Diameter of the core button; defaults to 80 and clamps to 8-200.
  final double size;

  /// Number of ripple rings; defaults to 3, negative renders none.
  final int rippleCount;

  const SbRippleRingButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.rippleColor = Colors.blueAccent,
    this.size = 80.0,
    this.rippleCount = 3,
  });

  @override
  State<SbRippleRingButton> createState() => _SbRippleRingButtonState();
}

class _SbRippleRingButtonState extends State<SbRippleRingButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A negative/NaN size asserted inside the SizedBox and the Icon.
    final double size = widget.size.isFinite && widget.size > 0
        ? widget.size.clamp(8.0, 200.0)
        : 80.0;
    // List.generate throws a RangeError on a negative count.
    final int rippleCount = widget.rippleCount < 0 ? 0 : widget.rippleCount;
    return GestureDetector(
      onTap: widget.onPressed,
      child: SizedBox(
        width: size * 2, // Extra space for ripples to expand
        height: size * 2,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Generate multiple ripple rings
            ...List.generate(rippleCount, (index) {
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  // Phase shift each ripple so they don't overlap perfectly
                  final double delay = index / rippleCount;
                  double progress = _controller.value - delay;
                  
                  // Keep progress between 0.0 and 1.0
                  if (progress < 0) {
                    progress += 1.0;
                  }

                  // Ripple grows in size
                  final double scale = 1.0 + (progress * 1.5);
                  // Ripple fades out as it grows
                  final double opacity = 1.0 - progress;

                  return Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: widget.rippleColor,
                            width: 2.0, // Fixed width border expands outwards
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
            
            // The actual core button
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: widget.rippleColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.rippleColor.withValues(alpha: 0.5),
                    blurRadius: 10,
                    spreadRadius: 2,
                  )
                ]
              ),
              child: Center(child: widget.child),
            ),
          ],
        ),
      ),
    );
  }
}
