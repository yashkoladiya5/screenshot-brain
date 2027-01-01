import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

/// A 3D tilt image: hovering (or panning on touch) tilts the [image] in
/// perspective toward the pointer by up to [maxTiltAngle] radians, smoothed
/// over 100 ms with an ease-out-cubic matrix tween, while the shadow shifts
/// opposite the tilt and a radial glare follows the pointer.
///
/// On exit the tilt springs flat over 300 ms with an ease-out-back curve;
/// under reduced motion the image never tilts and resets instantly. The
/// image is scaled to 105% so tilting never exposes its edges, clipped to
/// [borderRadius] (default [SBRadius.md]), and an optional [caption] is
/// drawn over a bottom-up black gradient in [captionColor] (default white).
/// [width] defaults to the incoming constraint and non-positive or
/// non-finite geometry renders as zero; a zero-size box is guarded against
/// NaN transforms. Image load errors show the default error widget.
class SbTiltImage extends StatefulWidget {
  /// The image to render with the tilt effect.
  final ImageProvider image;

  /// Width of the image; defaults to the incoming width constraint.
  final double width;

  /// Height of the image; defaults to 250.
  final double height;

  /// Corner radius of the image; defaults to [SBRadius.md].
  final double borderRadius;

  /// Maximum tilt in radians; defaults to 0.15.
  final double maxTiltAngle;

  /// Optional caption shown over a gradient at the bottom.
  final String? caption;

  /// Color of the caption text; defaults to white.
  final Color? captionColor;

  const SbTiltImage({
    super.key,
    required this.image,
    this.width = double.infinity,
    this.height = 250.0,
    this.borderRadius = SBRadius.md,
    this.maxTiltAngle = 0.15,
    this.caption,
    this.captionColor,
  });

  @override
  State<SbTiltImage> createState() => _SbTiltImageState();
}

class _SbTiltImageState extends State<SbTiltImage>
    with SingleTickerProviderStateMixin {
  late AnimationController _resetController;
  late Animation<Offset> _resetAnimation;

  Offset _tiltOffset = Offset.zero;
  bool _isHovering = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _resetAnimation = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _resetController, curve: Curves.easeOutBack),
        );

    _resetController.addListener(() {
      if (_resetController.isAnimating) {
        setState(() {
          _tiltOffset = _resetAnimation.value;
        });
      }
    });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _onPointerMove(PointerEvent event, Size size) {
    if (_reduceMotion) return;
    if (_resetController.isAnimating) {
      _resetController.stop();
    }

    // A zero-sized image made both divisors zero, and the NaN offset reached
    // the transform matrix.
    final double halfWidth = size.width / 2;
    final double halfHeight = size.height / 2;
    if (!halfWidth.isFinite ||
        !halfHeight.isFinite ||
        halfWidth <= 0 ||
        halfHeight <= 0) {
      return;
    }

    // Calculate normalized offset from center (-1 to 1)
    final double dx = (event.localPosition.dx - halfWidth) / halfWidth;
    final double dy = (event.localPosition.dy - halfHeight) / halfHeight;

    setState(() {
      _isHovering = true;
      _tiltOffset = Offset(dx.clamp(-1.0, 1.0), dy.clamp(-1.0, 1.0));
    });
  }

  void _onPointerExit() {
    setState(() {
      _isHovering = false;
      if (_reduceMotion) {
        _tiltOffset = Offset.zero;
      }
    });
    if (_reduceMotion) return;

    _resetAnimation = Tween<Offset>(begin: _tiltOffset, end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _resetController, curve: Curves.easeOutBack),
        );

    _resetController.forward(from: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    // A negative/NaN radius asserted inside BorderRadius.circular.
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = widget.width == double.infinity
            ? (constraints.maxWidth.isFinite ? constraints.maxWidth : 0.0)
            : (widget.width.isFinite && widget.width > 0 ? widget.width : 0.0);
        final double height =
            widget.height.isFinite && widget.height > 0 ? widget.height : 0.0;

        // Active offset based on hover or animation
        final activeOffset = _isHovering || _resetController.isAnimating
            ? _tiltOffset
            : Offset.zero;

        // X tilt is controlled by Y offset
        final double rotateX = -activeOffset.dy * widget.maxTiltAngle;
        // Y tilt is controlled by X offset
        final double rotateY = activeOffset.dx * widget.maxTiltAngle;

        final transform = Matrix4.identity()
          ..setEntry(3, 2, 0.001) // Add perspective
          ..rotateX(rotateX)
          ..rotateY(rotateY);

        return MouseRegion(
          onHover: (event) => _onPointerMove(event, Size(width, height)),
          onExit: (_) => _onPointerExit(),
          child: GestureDetector(
            onPanUpdate: (details) => _onPointerMove(
              PointerHoverEvent(position: details.localPosition),
              Size(width, height),
            ),
            onPanEnd: (_) => _onPointerExit(),
            child: TweenAnimationBuilder<Matrix4>(
              tween: Matrix4Tween(begin: transform, end: transform),
              duration: _reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 100),
              curve: Curves.easeOutCubic,
              builder: (context, matrix, child) {
                return Transform(
                  transform: matrix,
                  alignment: FractionalOffset.center,
                  child: Container(
                    width: width,
                    height: height,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 15,
                          spreadRadius: -2,
                          offset: Offset(
                            -activeOffset.dx * 15,
                            -activeOffset.dy * 15 + 10,
                          ),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(radius),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Base Image (scales up slightly to prevent edge clipping during tilt)
                          Transform.scale(
                            scale: 1.05,
                            child: Image(
                              image: widget.image,
                              fit: BoxFit.cover,
                            ),
                          ),

                          // Optional Caption overlay
                          if (widget.caption != null)
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(SBSpacing.md),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.8),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                                child: Text(
                                  widget.caption!,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color:
                                            widget.captionColor ?? Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ),
                            ),

                          // Lighting / Glare effect overlay
                          if (_isHovering || _resetController.isAnimating)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: FractionalOffset(
                                      (activeOffset.dx + 1) /
                                          2, // Map -1..1 to 0..1
                                      (activeOffset.dy + 1) / 2,
                                    ),
                                    radius: 1.2,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.2),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.6],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
