import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbSkeletonLoader extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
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

class SbSkeletonPlaceholders {
  SbSkeletonPlaceholders._();

  /// A row of [count] mixed skeleton blocks sized like a list tile, for the
  /// library/detail loading placeholders. Each block is individually sized so
  /// the shimmer does not collapse into a full-width bar.
  static Widget listPlaceholder({
    int count = 5,
    double rowHeight = SBSizes.listRowHeight,
    String semanticLabel = 'Loading list',
  }) {
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SBSpacing.lg,
                  vertical: SBSpacing.sm,
                ),
                child: Row(
                  children: [
                    SbSkeletonLoader(
                      width: rowHeight - SBSpacing.xl,
                      height: rowHeight - SBSpacing.xl,
                      borderRadius: SBRadius.md,
                    ),
                    const SizedBox(width: SBSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SbSkeletonLoader(
                            width: double.infinity,
                            height: 14,
                          ),
                          const SizedBox(height: SBSpacing.sm),
                          FractionallySizedBox(
                            widthFactor: i.isEven ? 0.55 : 0.7,
                            alignment: AlignmentDirectional.centerStart,
                            child: const SbSkeletonLoader(
                              width: double.infinity,
                              height: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
