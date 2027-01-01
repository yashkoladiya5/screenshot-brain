import 'package:flutter/material.dart';

/// A staggered entrance list: each row in [children] fades in while sliding
/// up from [slideOffset] over [duration] with an ease-out-cubic curve,
/// starting [delay] after the previous row — the delay for row N is
/// [delay] x N.
///
/// The list shrink-wraps and never scrolls so it composes inside existing
/// scroll views. A negative [duration] is clamped to 1 ms; a non-finite
/// [slideOffset] falls back to the resting pose. Under reduced motion every
/// row renders settled immediately with no delay. There is no replay when
/// the list changes because each row animates once on mount.
class SbStaggeredList extends StatelessWidget {
  /// The rows to animate in, top to bottom.
  final List<Widget> children;

  /// Stagger between consecutive rows; defaults to 50 ms.
  final Duration delay;

  /// Length of one row's fade-and-slide; defaults to 400 ms.
  final Duration duration;

  /// Offset rows slide in from (in logical pixels); defaults to 50 px below.
  final Offset slideOffset;

  const SbStaggeredList({
    super.key,
    required this.children,
    this.delay = const Duration(milliseconds: 50),
    this.duration = const Duration(milliseconds: 400),
    this.slideOffset = const Offset(0.0, 50.0),
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: children.length,
      itemBuilder: (context, index) {
        return _StaggeredItem(
          delay: delay * index,
          duration: duration,
          slideOffset: slideOffset,
          child: children[index],
        );
      },
    );
  }
}

class _StaggeredItem extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset slideOffset;

  const _StaggeredItem({
    required this.child,
    required this.delay,
    required this.duration,
    required this.slideOffset,
  });

  @override
  State<_StaggeredItem> createState() => _StaggeredItemState();
}

class _StaggeredItemState extends State<_StaggeredItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    // AnimationController asserts on a negative duration; a caller computing
    // it from data would crash the first frame.
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.duration,
    );

    _slideAnimation = Tween<Offset>(
      begin: widget.slideOffset,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    Future.delayed(widget.delay, () {
      // Reduced motion shows the settled row immediately; the delay may also
      // have resolved after disposal.
      if (!mounted || _reduceMotion) return;
      _controller.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion && _controller.value != 1.0) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final offset = _slideAnimation.value;
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Transform.translate(
            // A NaN slideOffset stayed NaN through the whole tween (it is
            // the tween's begin) and asserted inside Transform.translate;
            // fall back to the resting pose instead.
            offset: offset.isFinite ? offset : Offset.zero,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
