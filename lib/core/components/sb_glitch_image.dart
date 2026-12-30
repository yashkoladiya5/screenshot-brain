import 'package:flutter/material.dart';
import 'dart:math' as math;

/// An image with a RGB-split glitch effect: while [isGlitching] is true the
/// [imageProvider] is painted as shifted cyan and red channels plus the
/// main image with a random horizontal slice (up to 20% tall) cut out and
/// displaced, re-randomised every [glitchFrequency] (a non-positive value
/// clamps to 1 ms so the controller can tick).
///
/// With [isGlitching] false — or under reduced motion — the clean image is
/// shown. Load failures fall back to a broken-image placeholder on the
/// surface container, and non-finite or non-positive [width]/[height]
/// render as zero. Announced to screen readers as an image labelled
/// [semanticLabel] (default "Glitch image"; a blank label is silent).
class SbGlitchImage extends StatefulWidget {
  /// The image to render and glitch.
  final ImageProvider imageProvider;

  /// Width of the image box; defaults to the incoming width constraint.
  final double width;

  /// Height of the image box; defaults to 300.
  final double height;

  /// Whether the glitch effect is active; defaults to true.
  final bool isGlitching;

  /// How often the glitch parameters re-randomise; defaults to 200 ms.
  final Duration glitchFrequency;

  /// Optional accessibility label; defaults to `Glitch image`.
  final String? semanticLabel;

  const SbGlitchImage({
    super.key,
    required this.imageProvider,
    this.width = double.infinity,
    this.height = 300.0,
    this.isGlitching = true,
    this.glitchFrequency = const Duration(milliseconds: 200),
    this.semanticLabel,
  });

  @override
  State<SbGlitchImage> createState() => _SbGlitchImageState();
}

class _SbGlitchImageState extends State<SbGlitchImage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.glitchFrequency <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.glitchFrequency,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Keep the un-glitched image instead of a flickering slice effect.
      _controller
        ..stop()
        ..value = 0.0;
    } else if (widget.isGlitching && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(SbGlitchImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.glitchFrequency != oldWidget.glitchFrequency) {
      _controller.duration = widget.glitchFrequency <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.glitchFrequency;
      if (widget.isGlitching && !_reduceMotion) _controller.repeat();
    }
    if (widget.isGlitching != oldWidget.isGlitching) {
      if (widget.isGlitching && !_reduceMotion) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// A failed image load used to throw straight into the console (or crash
  /// tests); every Image site now shares this graceful fallback.
  Widget _imageFallback(BuildContext context, Object error, StackTrace? stack) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_rounded,
        size: 40,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final label = (widget.semanticLabel ?? 'Glitch image').trim();
    return Semantics(
      image: true,
      label: label.isEmpty ? null : label,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        height: height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            // Reduced motion keeps the clean image; the previous condition
            // ignored the preference and rendered static random slices.
            if (!widget.isGlitching || _reduceMotion) {
              return Image(
                image: widget.imageProvider,
                width: width,
                height: height,
                fit: BoxFit.cover,
                errorBuilder: _imageFallback,
              );
            }

            // Randomize glitch parameters on every frame
            final double cyanOffsetX = (_random.nextDouble() - 0.5) * 10;
            final double redOffsetX = (_random.nextDouble() - 0.5) * 10;

            final double sliceTop = _random
                .nextDouble(); // 0.0 to 1.0 percentage
            final double sliceHeight =
                _random.nextDouble() * 0.2; // Max 20% slice height
            final double sliceOffsetX = (_random.nextDouble() - 0.5) * 20;

            return Stack(
              fit: StackFit.expand,
              children: [
                // 1. Cyan channel shift
                Transform.translate(
                  offset: Offset(cyanOffsetX, 0),
                  child: ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Colors.cyan, Colors.cyan],
                    ).createShader(bounds),
                    child: Image(
                      image: widget.imageProvider,
                      fit: BoxFit.cover,
                      errorBuilder: _imageFallback,
                    ),
                  ),
                ),

                // 2. Red channel shift
                Transform.translate(
                  offset: Offset(redOffsetX, 0),
                  child: ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Colors.red, Colors.red],
                    ).createShader(bounds),
                    child: Image(
                      image: widget.imageProvider,
                      fit: BoxFit.cover,
                      // Use a blend mode that combines the colors correctly
                      colorBlendMode: BlendMode.screen,
                    ),
                  ),
                ),

                // 3. The main image sliced
                ClipPath(
                  clipper: _GlitchClipper(
                    sliceTop: sliceTop,
                    sliceHeight: sliceHeight,
                    invert: true,
                  ),
                  child: Image(
                    image: widget.imageProvider,
                    fit: BoxFit.cover,
                    errorBuilder: _imageFallback,
                  ),
                ),

                // 4. The shifted slice
                Transform.translate(
                  offset: Offset(sliceOffsetX, 0),
                  child: ClipPath(
                    clipper: _GlitchClipper(
                      sliceTop: sliceTop,
                      sliceHeight: sliceHeight,
                      invert: false,
                    ),
                    child: Image(
                      image: widget.imageProvider,
                      fit: BoxFit.cover,
                      errorBuilder: _imageFallback,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GlitchClipper extends CustomClipper<Path> {
  final double sliceTop;
  final double sliceHeight;
  final bool invert;

  _GlitchClipper({
    required this.sliceTop,
    required this.sliceHeight,
    required this.invert,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    final double topY = size.height * sliceTop;
    final double bottomY = topY + (size.height * sliceHeight);

    if (invert) {
      // Cut OUT the slice
      path.addRect(Rect.fromLTWH(0, 0, size.width, topY));
      path.addRect(
        Rect.fromLTWH(0, bottomY, size.width, size.height - bottomY),
      );
    } else {
      // KEEP ONLY the slice
      path.addRect(Rect.fromLTWH(0, topY, size.width, bottomY - topY));
    }

    return path;
  }

  @override
  bool shouldReclip(covariant _GlitchClipper oldClipper) {
    return oldClipper.sliceTop != sliceTop ||
        oldClipper.sliceHeight != sliceHeight ||
        oldClipper.invert != invert;
  }
}
