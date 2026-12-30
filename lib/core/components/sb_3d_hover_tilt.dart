import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A card that tilts in 3D toward the hovering pointer, with the tilt
/// easing back to flat over 300 ms when the pointer leaves.
///
/// The pointer position is normalised against the rendered box and scaled
/// by [maxTilt] (clamped to [0, pi/2]; a non-finite value falls back to
/// 0.2). Under reduced motion the tilt is skipped and the card stays flat.
/// A drop shadow follows the tilt.
class Sb3DHoverTilt extends StatefulWidget {
  /// The card content, clipped to a 16 px radius.
  final Widget child;

  /// Card width; defaults to 300.
  final double width;

  /// Card height; defaults to 400.
  final double height;

  /// Maximum tilt in radians at the card edges; defaults to 0.2.
  final double maxTilt;

  const Sb3DHoverTilt({
    super.key,
    required this.child,
    this.width = 300,
    this.height = 400,
    this.maxTilt = 0.2,
  });

  @override
  State<Sb3DHoverTilt> createState() => _Sb3DHoverTiltState();
}

class _Sb3DHoverTiltState extends State<Sb3DHoverTilt>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Offset _tilt = Offset.zero;

  /// The tilt captured when the pointer left, so the exit animation lerps
  /// from a fixed start. Lerping from the moving `_tilt` on every tick
  /// compounded the interpolation (each tick decayed an already-decayed
  /// value) and never reached zero on schedule.
  Offset _tiltFromExit = Offset.zero;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _controller.addListener(() {
      if (!mounted) return;
      setState(() {
        _tilt =
            Offset.lerp(
              _tiltFromExit,
              Offset.zero,
              _controller.value,
            ) ??
            Offset.zero;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHover(PointerEvent event) {
    if (!mounted || _reduceMotion) return;

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final localPosition = renderBox.globalToLocal(event.position);

    // A box measured at zero width or height (a collapsed parent) divided to
    // NaN, and NaN multiplied by maxTilt is still NaN, so the transform
    // matrix was built from NaN entries.
    final double normalizedX =
        (localPosition.dx / (size.width <= 0 ? 1.0 : size.width)) * 2 - 1;
    final double normalizedY =
        (localPosition.dy / (size.height <= 0 ? 1.0 : size.height)) * 2 - 1;

    setState(() {
      // A NaN maxTilt poisoned the transform matrix; clamp to a sane tilt
      // window (a full quarter turn reads as a spin, not a tilt).
      final maxTilt = widget.maxTilt.isFinite
          ? widget.maxTilt.clamp(0.0, math.pi / 2)
          : 0.2;
      _tilt = Offset(
        -normalizedY * maxTilt,
        normalizedX * maxTilt,
      );
    });
  }

  void _onEnter(PointerEnterEvent event) {
    _controller.stop();
  }

  void _onExit(PointerExitEvent event) {
    if (_reduceMotion) {
      setState(() => _tilt = Offset.zero);
      return;
    }
    _tiltFromExit = _tilt;
    _controller.forward(from: 0.0);
  }


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: _onEnter,
      onHover: _onHover,
      onExit: _onExit,
      child: TweenAnimationBuilder<Offset>(
        tween: Tween<Offset>(begin: Offset.zero, end: _tilt),
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        builder: (context, currentTilt, child) {
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateX(currentTilt.dx)
              ..rotateY(currentTilt.dy),
            child: Container(
              width: widget.width,
              height: widget.height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: Offset(
                      -currentTilt.dy * 40,
                      currentTilt.dx * 40 + 10,
                    ),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16.0),
                child: widget.child,
              ),
            ),
          );
        },
      ),
    );
  }
}
