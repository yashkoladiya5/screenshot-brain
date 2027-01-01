import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A pulsing loading skeleton: a rounded [borderRadius] block in the theme's
/// outline-variant color that breathes between 30% and 70% opacity over a
/// 1.5 s ease-in-out loop.
///
/// Under reduced motion the pulse freezes at half opacity. [width] and
/// [height] are required; non-finite or non-positive values (and a
/// non-positive [borderRadius]) render as zero. The block is excluded from
/// semantics and announced as a live region "Loading" unless
/// [semanticLabel] is blank for a decorative placeholder.
class SbSkeleton extends StatefulWidget {
  /// Width of the placeholder block; non-finite or non-positive renders as
  /// zero.
  final double width;

  /// Height of the placeholder block; non-finite or non-positive renders as
  /// zero.
  final double height;

  /// Corner radius; defaults to [SBRadius.sm].
  final double borderRadius;

  /// Accessibility announcement; empty hides a decorative placeholder.
  final String semanticLabel;

  const SbSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = SBRadius.sm,
    this.semanticLabel = 'Loading',
  });

  @override
  State<SbSkeleton> createState() => _SbSkeletonState();
}

class _SbSkeletonState extends State<SbSkeleton>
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
    final colorScheme = Theme.of(context).colorScheme;
    final baseColor = colorScheme.outlineVariant;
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
        animation: _animation,
        builder: (context, child) {
          return Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: baseColor.withValues(alpha: _animation.value),
              borderRadius: BorderRadius.circular(radius),
            ),
          );
        },
      ),
    );
    if (label.isEmpty) return skeleton;
    return Semantics(label: label, liveRegion: true, child: skeleton);
  }
}
