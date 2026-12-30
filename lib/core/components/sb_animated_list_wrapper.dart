import 'package:flutter/material.dart';

/// A list that staggers its [children] in: each row fades and slides up
/// from [startOffset] over [itemDuration], starting [staggerDuration] after
/// the previous row.
///
/// Staggering is capped at [maxStaggerSteps] rows so long lists do not take
/// minutes to appear; the rest animate together. The animation replays when
/// the child count changes, negative durations are clamped to zero, and
/// under reduced motion every row renders in place. The inner list never
/// scrolls by default so the wrapper can sit inside an existing scroll view.
class SbAnimatedListWrapper extends StatefulWidget {
  /// The rows to stagger in; an empty list renders nothing.
  final List<Widget> children;

  /// Delay between consecutive rows; defaults to 100 ms.
  final Duration staggerDuration;

  /// Length of one row's fade-and-slide; defaults to 400 ms.
  final Duration itemDuration;

  /// Offset rows slide in from; defaults to 50 px below.
  final Offset startOffset;

  /// The scroll physics of the inner list; defaults to never-scroll so the
  /// wrapper can be dropped into an existing scroll view.
  final ScrollPhysics? physics;

  /// Maximum staggering steps: past this index, items animate together so a
  /// 100-row list does not take ten seconds to finish appearing.
  final int maxStaggerSteps;

  const SbAnimatedListWrapper({
    super.key,
    required this.children,
    this.staggerDuration = const Duration(milliseconds: 100),
    this.itemDuration = const Duration(milliseconds: 400),
    this.startOffset = const Offset(0, 50),
    this.physics,
    this.maxStaggerSteps = 12,
  });

  @override
  State<SbAnimatedListWrapper> createState() => _SbAnimatedListWrapperState();
}

class _SbAnimatedListWrapperState extends State<SbAnimatedListWrapper>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  Duration _totalDuration() {
    // Negative knob values would make the total negative, and an
    // AnimationController asserts on a negative duration.
    final stagger = widget.staggerDuration.isNegative
        ? Duration.zero
        : widget.staggerDuration;
    final item = widget.itemDuration.isNegative
        ? Duration.zero
        : widget.itemDuration;
    return Duration(
      milliseconds: stagger.inMilliseconds * widget.children.length +
          item.inMilliseconds,
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _totalDuration());
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Reduced motion renders every item in place with no stagger.
      _controller
        ..stop()
        ..value = 1.0;
    }
  }

  @override
  void didUpdateWidget(SbAnimatedListWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.children.length != oldWidget.children.length) {
      _controller.duration = _totalDuration();
      _reduceMotion ? _controller.value = 1.0 : _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.children.isEmpty) return const SizedBox.shrink();
    return ListView.builder(
      shrinkWrap: true,
      physics: widget.physics ?? const NeverScrollableScrollPhysics(),
      itemCount: widget.children.length,
      itemBuilder: (context, index) {
        // Calculate the start and end time for this specific item's animation
        // Both knobs are public and nullable-by-value: passing Duration.zero
        // to skip the animation made the total zero, and dividing by it
        // produced NaN intervals that Interval asserts on.
        final totalMs = _controller.duration!.inMilliseconds;
        if (totalMs <= 0) {
          return widget.children[index];
        }
        final cappedIndex = index > widget.maxStaggerSteps
            ? widget.maxStaggerSteps
            : index;
        final double start =
            (widget.staggerDuration.inMilliseconds * cappedIndex) / totalMs;
        final double end =
            start + (widget.itemDuration.inMilliseconds / totalMs);

        final Animation<double> opacityAnim =
            Tween<double>(begin: 0.0, end: 1.0).animate(
              CurvedAnimation(
                parent: _controller,
                curve: Interval(
                  start,
                  end.clamp(0.0, 1.0),
                  curve: Curves.easeOutCubic,
                ),
              ),
            );

        final Animation<Offset> slideAnim =
            Tween<Offset>(begin: widget.startOffset, end: Offset.zero).animate(
              CurvedAnimation(
                parent: _controller,
                curve: Interval(
                  start,
                  end.clamp(0.0, 1.0),
                  curve: Curves.easeOutCubic,
                ),
              ),
            );

        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final value = opacityAnim.value;
            if (value >= 1) return child ?? const SizedBox.shrink();
            return Opacity(
              opacity: opacityAnim.value,
              child: Transform.translate(offset: slideAnim.value, child: child),
            );
          },
          child: widget.children[index],
        );
      },
    );
  }
}
