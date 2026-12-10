import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const SbSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = SBRadius.sm,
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
    final width = widget.width < 0 ? 0.0 : widget.width;
    final height = widget.height < 0 ? 0.0 : widget.height;
    final radius = widget.borderRadius < 0 ? 0.0 : widget.borderRadius;

    return Semantics(
      label: 'Loading',
      liveRegion: true,
      child: ExcludeSemantics(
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
      ),
    );
  }
}
