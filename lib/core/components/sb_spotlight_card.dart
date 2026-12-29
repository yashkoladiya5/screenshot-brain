import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

/// A card with a spotlight that follows the pointer: a radial highlight in
/// [spotlightColor] tracks mouse hover (or touch drag), fading in on enter
/// and out on exit over 300 ms, while [child] stays drawn on top.
///
/// Under reduced motion the spotlight never appears. Dimension inputs are
/// sanitized: a non-finite [width] expands to fill the parent, a negative
/// finite width or a non-positive/non-finite [height] collapses that side,
/// and a bad [borderRadius] squares the corners.
class SbSpotlightCard extends StatefulWidget {
  /// The card's content, drawn above the spotlight.
  final Widget child;

  /// The card's width; defaults to filling the parent. A non-finite width
  /// expands to fill the parent, a negative finite width collapses to
  /// zero.
  final double width;

  /// The card's height; defaults to `200`.
  final double height;

  /// The spotlight's color; defaults to 20% alpha white.
  final Color spotlightColor;

  /// The corner radius; defaults to [SBRadius.lg].
  final double borderRadius;

  /// The card's background; defaults to 50% alpha
  /// `colorScheme.surfaceContainerHighest`.
  final Color? backgroundColor;

  /// The card's border; defaults to 20% alpha `colorScheme.outlineVariant`.
  final Color? borderColor;

  const SbSpotlightCard({
    super.key,
    required this.child,
    this.width = double.infinity,
    this.height = 200.0,
    this.spotlightColor = const Color(0x33FFFFFF), // Highly translucent white
    this.borderRadius = SBRadius.lg,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  State<SbSpotlightCard> createState() => _SbSpotlightCardState();
}

class _SbSpotlightCardState extends State<SbSpotlightCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late CurvedAnimation _fadeAnimation;

  Offset _pointerPosition = Offset.zero;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _fadeAnimation.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _onPointerMove(PointerEvent event) {
    if (_reduceMotion) return;
    setState(() {
      _pointerPosition = event.localPosition;
    });
    if (!_fadeController.isAnimating && _fadeController.value != 1.0) {
      _fadeController.forward();
    }
  }

  void _onPointerExit(PointerEvent event) {
    if (_reduceMotion) return;
    _fadeController.reverse();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _fadeController
        ..stop()
        ..value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg =
        widget.backgroundColor ??
        theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
    final border =
        widget.borderColor ??
        theme.colorScheme.outlineVariant.withValues(alpha: 0.2);
    final width = widget.width.isFinite
        ? (widget.width < 0 ? 0.0 : widget.width)
        : double.infinity;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;

    return MouseRegion(
      onHover: _onPointerMove,
      onExit: _onPointerExit,
      child: GestureDetector(
        onPanUpdate: (details) =>
            _onPointerMove(PointerHoverEvent(position: details.localPosition)),
        onPanEnd: (_) => _onPointerExit(const PointerExitEvent()),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(
            children: [
              // 1. Base Background
              Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: border),
                ),
              ),

              // 2. The Animated Spotlight Overlay
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _fadeAnimation,
                  builder: (context, child) {
                    if (_fadeAnimation.value == 0.0) {
                      return const SizedBox.shrink();
                    }

                    return Opacity(
                      opacity: _fadeAnimation.value,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            // A collapsed card (zero width or height) made this
                            // 0/0, and clamp passes NaN through, which the
                            // Alignment behind FractionalOffset rejects.
                            center: FractionalOffset(
                              (_pointerPosition.dx / (width <= 0 ? 1.0 : width))
                                  .clamp(0.0, 1.0),
                              (_pointerPosition.dy /
                                      (height <= 0 ? 1.0 : height))
                                  .clamp(0.0, 1.0),
                            ),
                            radius: 1.5,
                            colors: [widget.spotlightColor, Colors.transparent],
                            stops: const [
                              0.0,
                              0.4,
                            ], // 0.4 ensures a tight, focused beam
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 3. The Content Overlay
              // Placed on top so the text/content is drawn *over* the spotlight
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(SBSpacing.md),
                  child: widget.child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
