import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A card with a glowing rainbow border: [child] sits on a
/// [backgroundColor] panel inset by [borderWidth], over a [glowColors]
/// sweep gradient that rotates once every 3 s behind it.
///
/// The gradient square is sized max(width, height) x 1.5 so its corners
/// never expose unpainted edges while rotating (a width-only square left
/// tall cards bare at top and bottom), and the whole stack is clipped to
/// [borderRadius]. Fewer than two [glowColors] fall back to red and blue.
/// Under reduced motion the rotation freezes at its start, and non-finite
/// or non-positive geometry renders as zero. The card carries [semanticLabel]
/// and still announces its child content.
class SbGlowingBorderCard extends StatefulWidget {
  /// The content shown on the inner card.
  final Widget child;

  /// Card width; defaults to 300.
  final double width;

  /// Card height; defaults to 400.
  final double height;

  /// Thickness of the gradient ring; defaults to 3.
  final double borderWidth;

  /// Outer corner radius; defaults to 16.
  final double borderRadius;

  /// Colors of the rotating sweep gradient (repeat the first at the end
  /// for a seamless loop).
  final List<Color> glowColors;

  /// Fill color of the inner card; defaults to near-black.
  final Color backgroundColor;

  /// Optional screen-reader label; child content is still announced.
  final String? semanticLabel;

  const SbGlowingBorderCard({
    super.key,
    required this.child,
    this.width = 300.0,
    this.height = 400.0,
    this.borderWidth = 3.0,
    this.borderRadius = 16.0,
    this.backgroundColor = const Color(0xFF1E1E1E),
    this.semanticLabel,
    this.glowColors = const [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.yellow,
      Colors.purple,
      Colors.red, // Repeat first color for seamless loop
    ],
  });

  @override
  State<SbGlowingBorderCard> createState() => _SbGlowingBorderCardState();
}

class _SbGlowingBorderCardState extends State<SbGlowingBorderCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0.0;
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
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    final borderWidth = widget.borderWidth.isFinite && widget.borderWidth > 0
        ? widget.borderWidth
        : 0.0;
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final colors = widget.glowColors.length >= 2
        ? widget.glowColors
        : [Colors.red, Colors.blue];
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // The rotating gradient border (slightly larger than inner card)
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: _controller.value * 2 * math.pi,
                    child: Container(
                      // Make it significantly larger than the box so the rotating gradient corners don't clip.
                      // Sized off the LARGER dimension: a width*1.5 square on a
                      // tall card (e.g. 200x400) left the top and bottom edges
                      // without a border once the rotation moved the corners.
                      width: math.max(width, height) * 1.5,
                      height: math.max(width, height) * 1.5,
                      decoration: BoxDecoration(
                        gradient: SweepGradient(colors: colors),
                      ),
                    ),
                  );
                },
              ),

              // Heavy blur on the rotating gradient to create a "glow" bleed effect
              Positioned.fill(
                child: BackdropFilter(
                  filter: ColorFilter.mode(
                    Colors.black.withValues(alpha: 0.1),
                    BlendMode.darken,
                  ),
                  child: Container(color: Colors.transparent),
                ),
              ),

              // The inner solid card that masks out the center of the gradient
              Container(
                width: math.max(0.0, width - (borderWidth * 2)),
                height: math.max(0.0, height - (borderWidth * 2)),
                decoration: BoxDecoration(
                  color: widget.backgroundColor,
                  borderRadius: BorderRadius.circular(
                    math.max(0.0, radius - borderWidth),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: widget.child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
