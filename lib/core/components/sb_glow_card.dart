import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// A card with a continuously rotating sweep-gradient border glow around
/// [glowColor], plus an interactive radial glow that follows the mouse
/// cursor while hovering.
///
/// The ambient border animation is paused when the platform requests
/// reduced motion. Dimension inputs are sanitized at build time instead of
/// crashing the layout: a non-finite [width] expands to fill the parent, a
/// negative or non-finite [height] collapses to zero, and a negative or
/// non-finite [borderRadius] squares the corners.
class SbGlowCard extends StatefulWidget {
  /// The card's content, layered above the glows.
  final Widget child;

  /// The card's width; defaults to filling the parent. A non-finite width
  /// (e.g. NaN) is treated as infinite, a negative finite width collapses
  /// the card to zero width.
  final double width;

  /// The card's height; defaults to `200`. Non-positive or non-finite
  /// values collapse the card to zero height.
  final double height;

  /// The solid fill painted behind the content; defaults to near-black.
  final Color baseColor;

  /// The glow color used by the rotating border and the hover spotlight;
  /// defaults to `Colors.cyanAccent`.
  final Color glowColor;

  /// The corner radius of the card; the glow border is drawn 2 px larger so
  /// the edge stays visible. Non-positive or non-finite values square the
  /// corners.
  final double borderRadius;

  const SbGlowCard({
    super.key,
    required this.child,
    this.width = double.infinity,
    this.height = 200.0,
    this.baseColor = const Color(0xFF1E1E1E),
    this.glowColor = Colors.cyanAccent,
    this.borderRadius = SBRadius.lg,
  });

  @override
  State<SbGlowCard> createState() => _SbGlowCardState();
}

class _SbGlowCardState extends State<SbGlowCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  Offset _mousePosition = Offset.zero;
  bool _isHovering = false;

  @override
  void initState() {
    super.initState();
    // Continuous idle animation for the ambient border glow
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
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

  void _onHover(PointerEvent event) {
    if (!mounted) return;

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final localPosition = renderBox.globalToLocal(event.position);

    setState(() {
      _mousePosition = localPosition;
    });
  }

  @override
  Widget build(BuildContext context) {
    // The inner guard used to read `widget.width < 0 ? 0.0 : widget.width`,
    // which let NaN through (NaN < 0 is false) into the card box.
    final width = widget.width.isFinite
        ? (widget.width > 0 ? widget.width : 0.0)
        : double.infinity;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onHover: _onHover,
      onExit: (_) => setState(() => _isHovering = false),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. The animating gradient border (Back layer)
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      radius + 2,
                    ), // Slightly larger to form a border
                    gradient: SweepGradient(
                      center: Alignment.center,
                      startAngle: 0.0,
                      endAngle: math.pi * 2,
                      colors: [
                        widget.glowColor.withValues(alpha: 0.1),
                        widget.glowColor,
                        widget.glowColor.withValues(alpha: 0.1),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                      transform: GradientRotation(
                        _controller.value * math.pi * 2,
                      ), // Rotate the gradient
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: widget.glowColor.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                );
              },
            ),

            // 2. The main physical card (Middle layer, slightly smaller to reveal border)
            Padding(
              padding: const EdgeInsets.all(
                2.0,
              ), // Thickness of the glowing border
              child: Container(
                decoration: BoxDecoration(
                  color: widget.baseColor,
                  borderRadius: BorderRadius.circular(radius),
                ),
                clipBehavior:
                    Clip.antiAlias, // So the inner glow doesn't bleed out
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // 3. The interactive cursor tracking radial glow (Inner layer)
                    if (_isHovering)
                      Positioned(
                        left:
                            _mousePosition.dx -
                            150, // Center the radial gradient on cursor
                        top: _mousePosition.dy - 150,
                        child: Container(
                          width: 300,
                          height: 300,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                widget.glowColor.withValues(alpha: 0.15),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 1.0],
                            ),
                          ),
                        ),
                      ),

                    // 4. The actual content (Top layer)
                    widget.child,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
