import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A pulsing placeholder block: a [width] x [height] shape in the theme's
/// surface-container color breathing between 30% and 70% opacity over a
/// 1.5 s ease-in-out loop, rectangular with [borderRadius] or round when
/// [isCircular].
///
/// Under reduced motion the pulse freezes at half opacity. Non-finite or
/// non-positive [width]/[height]/[borderRadius] render as zero. The block
/// is excluded from semantics and announced as a live region "Loading"
/// unless [semanticLabel] is blank (decorative skeletons next to a parent
/// announcement).
class SbSkeletonLoader extends StatefulWidget {
  /// Width of the placeholder; defaults to none — required, clamps to zero.
  final double width;

  /// Height of the placeholder; required, clamps to zero.
  final double height;

  /// Corner radius when not circular; defaults to [SBRadius.sm].
  final double borderRadius;

  /// Renders the placeholder as a circle instead of a rounded rectangle;
  /// defaults to false.
  final bool isCircular;

  /// Accessibility label announced while the placeholder is shown.
  final String semanticLabel;

  const SbSkeletonLoader({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = SBRadius.sm,
    this.isCircular = false,
    this.semanticLabel = 'Loading',
  });

  @override
  State<SbSkeletonLoader> createState() => _SbSkeletonLoaderState();
}

class _SbSkeletonLoaderState extends State<SbSkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _animation = Tween<double>(
      begin: 0.3,
      end: 0.7,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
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
    final colorScheme = theme.colorScheme;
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

    return Semantics(
      label: label.isEmpty ? null : label,
      liveRegion: true,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: _animation.value,
                ),
                shape: widget.isCircular ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: widget.isCircular
                    ? null
                    : BorderRadius.circular(radius),
              ),
            );
          },
        ),
      ),
    );
  }
}
