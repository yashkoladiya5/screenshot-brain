import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A loading placeholder card: a rounded block of [baseColor] swept
/// diagonally by a [highlightColor] shimmer band that slides across over a
/// 1.5 s repeating loop, with a slight diagonal tilt for a natural sweep.
///
/// Under reduced motion the shimmer freezes mid-slide. Colors default to the
/// theme's surface container and surface; non-finite or non-positive
/// [width]/[height]/[borderRadius] render as zero. The skeleton itself is
/// excluded from semantics and announced as a live region "Loading" unless
/// [semanticLabel] is blank (for decorative skeletons next to a parent
/// announcement).
class SbShimmerCard extends StatefulWidget {
  /// Width of the card; defaults to the incoming width constraint, and
  /// non-finite or non-positive values render as zero.
  final double width;

  /// Height of the card; defaults to 120.
  final double height;

  /// Corner radius; defaults to [SBRadius.md].
  final double borderRadius;

  /// Base fill color; defaults to the theme's surface container.
  final Color? baseColor;

  /// Color of the sweeping highlight; defaults to the theme's surface.
  final Color? highlightColor;

  /// Accessibility announcement; set to an empty string to hide a skeleton
  /// that is decorative next to a parent loading announcement.
  final String semanticLabel;

  const SbShimmerCard({
    super.key,
    this.width = double.infinity,
    this.height = 120.0,
    this.borderRadius = SBRadius.md,
    this.baseColor,
    this.highlightColor,
    this.semanticLabel = 'Loading',
  });

  @override
  State<SbShimmerCard> createState() => _SbShimmerCardState();
}

class _SbShimmerCardState extends State<SbShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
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
    final theme = Theme.of(context);
    final base = widget.baseColor ?? theme.colorScheme.surfaceContainerHighest;
    final highlight = widget.highlightColor ?? theme.colorScheme.surface;
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    final label = widget.semanticLabel.trim();
    final skeleton = ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: const Alignment(-1.0, -0.5),
                end: const Alignment(2.0, 0.5),
                stops: const [0.0, 0.3, 0.6, 1.0],
                colors: [base, base, highlight, base],
                // Slide the gradient across the container based on the animation value
                transform: _SlidingGradientTransform(
                  slidePercent: _controller.value,
                ),
              ),
            ),
          );
        },
      ),
    );
    if (label.isEmpty) return skeleton;
    return Semantics(label: label, liveRegion: true, child: skeleton);
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double slidePercent;

  const _SlidingGradientTransform({required this.slidePercent});

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    // We want the gradient to slide from way off left to way off right
    final double slideDistance = bounds.width * 2;
    // Map the 0.0 -> 1.0 animation into an actual pixel translation
    final double dx = (slidePercent * slideDistance) - (slideDistance / 2);
    return Matrix4.translationValues(dx, 0.0, 0.0);
  }
}
