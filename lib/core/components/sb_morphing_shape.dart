import 'package:flutter/material.dart';
import 'dart:math' as math;

/// An organic blob that continuously morphs its outline: a filled shape
/// clipped by a path whose radius wobbles with layered sine waves over a
/// 4-second loop, scaled by [speedMultiplier].
///
/// An optional [child] is centered inside the blob. Under reduced motion
/// the morph parks at its midpoint instead of looping. A non-positive or
/// non-finite [size] falls back to the default `200`, and a zero or
/// negative [speedMultiplier] is floored so the loop duration can never
/// become infinite or throw.
class SbMorphingShape extends StatefulWidget {
  /// The blob's width and height; defaults to `200`.
  final double size;

  /// The blob's fill color; defaults to `colorScheme.primaryContainer`.
  final Color? color;

  /// How fast the morph loop runs; `1.0` is the default 4 s cycle, larger
  /// values speed it up.
  final double speedMultiplier;

  /// Optional content centered inside the blob.
  final Widget? child;

  const SbMorphingShape({
    super.key,
    this.size = 200.0,
    this.color,
    this.speedMultiplier = 1.0,
    this.child,
  });

  @override
  State<SbMorphingShape> createState() => _SbMorphingShapeState();
}

class _SbMorphingShapeState extends State<SbMorphingShape> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      // A zero multiplier made the truncating division Infinity, and rounding
      // that throws UnsupportedError out of initState.
      duration: Duration(
        milliseconds: (4000 / math.max(0.01, widget.speedMultiplier)).round(),
      ),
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
    // A negative/NaN size asserted inside the shape box.
    final double size = widget.size.isFinite && widget.size > 0
        ? widget.size
        : 200.0;
    final theme = Theme.of(context);
    final shapeColor = widget.color ?? theme.colorScheme.primaryContainer;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ClipPath(
          clipper: _OrganicBlobClipper(
            progress: _controller.value,
          ),
          child: Container(
            width: size,
            height: size,
            color: shapeColor,
            alignment: Alignment.center,
            child: widget.child,
          ),
        );
      },
    );
  }
}

class _OrganicBlobClipper extends CustomClipper<Path> {
  final double progress;

  _OrganicBlobClipper({required this.progress});

  @override
  Path getClip(Size size) {
    final path = Path();
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // We use a combination of sine waves based on the angle and time (progress)
    // to calculate a continuously morphing radius for a blob shape.
    
    // The number of "lobes" or points on the blob
    const numPoints = 8;
    
    // Time variable mapped to radians
    final t = progress * math.pi * 2;

    // Start path at angle 0
    double getRadiusForAngle(double angle) {
      // Complex waveform to make it look organic
      final wave1 = math.sin(angle * 3 + t) * 0.1;
      final wave2 = math.cos(angle * 2 - t * 1.5) * 0.08;
      final wave3 = math.sin(angle * 5 + t * 2) * 0.04;
      
      // Base radius (0.75) + waves, keeps it mostly circular but squishy
      return radius * (0.78 + wave1 + wave2 + wave3);
    }

    final double startRadius = getRadiusForAngle(0);
    path.moveTo(center.dx + startRadius, center.dy);

    for (int i = 1; i <= numPoints * 4; i++) { // higher resolution for smoothness
      final angle = (i * math.pi * 2) / (numPoints * 4);
      final r = getRadiusForAngle(angle);
      
      final dx = center.dx + math.cos(angle) * r;
      final dy = center.dy + math.sin(angle) * r;
      
      path.lineTo(dx, dy);
    }

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _OrganicBlobClipper oldClipper) {
    return oldClipper.progress != progress;
  }
}
