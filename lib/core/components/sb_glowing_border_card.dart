import 'package:flutter/material.dart';
import 'dart:math' as math;

class SbGlowingBorderCard extends StatefulWidget {
  final Widget child;
  final double width;
  final double height;
  final double borderWidth;
  final double borderRadius;
  final List<Color> glowColors;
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
