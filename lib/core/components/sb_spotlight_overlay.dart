import 'package:flutter/material.dart';
import 'dart:ui' as ui;

/// A spotlight coach-mark overlay: [child] renders underneath a full-screen
/// [overlayColor] veil with a circular hole cut out around the widget
/// identified by [targetKey], plus a soft white rim glow.
///
/// The hole opens from the screen's diagonal down to [spotlightRadius] over
/// 500 ms with an ease-out-back bounce while the veil fades in; with
/// [animateIn] false — or under reduced motion — it lands immediately. The
/// target is located in this overlay's coordinate space so nested overlays
/// highlight the right spot. Tapping anywhere invokes [onDismiss], and the
/// veil is announced as a "Dismiss spotlight" button. Before the target has
/// laid out, only [child] is rendered. A non-finite or non-positive
/// [spotlightRadius] renders no hole.
class SbSpotlightOverlay extends StatefulWidget {
  /// The screen content shown beneath the veil.
  final Widget child;

  /// Locates the widget to spotlight; its centre becomes the hole's centre.
  final GlobalKey targetKey;

  /// Radius of the cutout; defaults to 60 and clamps to zero.
  final double spotlightRadius;

  /// Color of the veil around the hole; defaults to 60% black.
  final Color overlayColor;

  /// Called when the veil is tapped.
  final VoidCallback? onDismiss;

  /// Whether the hole animates open; defaults to true.
  final bool animateIn;

  const SbSpotlightOverlay({
    super.key,
    required this.child,
    required this.targetKey,
    this.spotlightRadius = 60.0,
    this.overlayColor = const Color(0x99000000),
    this.onDismiss,
    this.animateIn = true,
  });

  @override
  State<SbSpotlightOverlay> createState() => _SbSpotlightOverlayState();
}

class _SbSpotlightOverlayState extends State<SbSpotlightOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Offset _targetCenter = Offset.zero;
  bool _hasTarget = false;

  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _calculateTarget();
      if (widget.animateIn && !_reduceMotion) {
        _controller.forward();
      } else {
        _controller.value = 1.0;
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  void _calculateTarget() {
    if (!mounted) return;
    final RenderBox? renderBox =
        widget.targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final size = renderBox.size;
      // Convert into this overlay's coordinate space; localToGlobal gave
      // screen coordinates, so a nested overlay drew the hole offset by its
      // own origin.
      final overlayBox = context.findRenderObject() as RenderBox?;
      final position = overlayBox == null
          ? renderBox.localToGlobal(Offset.zero)
          : renderBox.localToGlobal(Offset.zero, ancestor: overlayBox);
      setState(() {
        _hasTarget = true;
        _targetCenter = Offset(
          position.dx + size.width / 2,
          position.dy + size.height / 2,
        );
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasTarget) {
      return widget.child; // Fallback before frame renders
    }

    final radius = widget.spotlightRadius.isFinite && widget.spotlightRadius > 0
        ? widget.spotlightRadius
        : 0.0;
    return Stack(
      children: [
        // 1. The actual screen content underneath
        widget.child,

        // 2. The Spotlight Overlay
        Positioned.fill(
          child: Semantics(
            button: true,
            label: 'Dismiss spotlight',
            onTap: widget.onDismiss,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: widget.onDismiss,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  // Animate the radius from a massive size (covering screen) down to the target radius
                  // Use easeOutBack to give it a little bounce when it lands
                  final CurvedAnimation curve = CurvedAnimation(
                    parent: _controller,
                    curve: Curves.easeOutBack,
                  );

                  final double screenMaxDim = MediaQuery.of(
                    context,
                  ).size.longestSide;

                  // Start big (no spotlight visible), animate down to target size
                  // easeOutBack overshoots past 1 and can drive the radius
                  // negative for a small spotlight on a large screen.
                  final double currentRadius = ui
                      .lerpDouble(screenMaxDim * 1.5, radius, curve.value)!
                      .clamp(0.0, screenMaxDim * 2);

                  // Animate opacity of the dark overlay
                  final Color currentColor = widget.overlayColor.withValues(
                    alpha: widget.overlayColor.a * curve.value.clamp(0.0, 1.0),
                  );

                  return CustomPaint(
                    painter: _SpotlightPainter(
                      center: _targetCenter,
                      radius: currentRadius,
                      overlayColor: currentColor,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final Color overlayColor;

  _SpotlightPainter({
    required this.center,
    required this.radius,
    required this.overlayColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // We use Path.combine to subtract a circle from a full screen rectangle

    // 1. The full screen dark overlay
    final Path overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    // 2. The spotlight hole
    final Path spotlightPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));

    // 3. Subtract the hole from the overlay
    final Path finalPath = Path.combine(
      PathOperation.difference,
      overlayPath,
      spotlightPath,
    );

    // Draw it
    canvas.drawPath(finalPath, Paint()..color = overlayColor);

    // Add a soft glowing rim around the spotlight hole
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.center != center ||
        oldDelegate.radius != radius ||
        oldDelegate.overlayColor != overlayColor;
  }
}
