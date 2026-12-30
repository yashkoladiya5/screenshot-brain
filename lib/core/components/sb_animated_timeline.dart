import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One milestone of an [SbAnimatedTimeline]: a [title] and [subtitle] with
/// an [icon], marked [isCompleted] once the milestone is done.
class TimelineItem {
  /// Milestone headline.
  final String title;

  /// Supporting copy under the headline.
  final String subtitle;

  /// Whether the milestone is done; completed nodes light up once the
  /// drawing animation reaches them.
  final bool isCompleted;

  /// Icon painted inside the node; defaults to a check circle.
  final IconData icon;

  TimelineItem({
    required this.title,
    required this.subtitle,
    this.isCompleted = false,
    this.icon = Icons.check_circle,
  });
}

/// A vertical timeline whose connecting line draws itself downwards over 2
/// seconds on load: each node pops in with an elastic scale as the line
/// reaches it, and completed-and-reached nodes light up in [activeColor]
/// with a glow while their content fades and slides in over 400 ms.
///
/// Changing the [items] length replays the drawing animation. Under reduced
/// motion the finished timeline is shown immediately. Each milestone is
/// announced with its title, subtitle and a "Completed"/"Pending" value.
/// Non-finite [iconSize] values fall back to 30 and are clamped to 8-200.
class SbAnimatedTimeline extends StatefulWidget {
  /// The milestones, top to bottom.
  final List<TimelineItem> items;

  /// Color of completed nodes, their glow and drawn line; defaults to blue
  /// accent.
  final Color activeColor;

  /// Color of pending nodes and the undrawn line; defaults to grey.
  final Color inactiveColor;

  /// Diameter of each node; defaults to 30.
  final double iconSize;

  const SbAnimatedTimeline({
    super.key,
    required this.items,
    this.activeColor = Colors.blueAccent,
    this.inactiveColor = Colors.grey,
    this.iconSize = 30.0,
  });

  @override
  State<SbAnimatedTimeline> createState() => _SbAnimatedTimelineState();
}

class _SbAnimatedTimelineState extends State<SbAnimatedTimeline> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  // We will animate the progress line drawing itself downwards
  late Animation<double> _lineProgress;

  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _lineProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );

    // Auto-play the timeline drawing animation on load
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Reduced motion shows the finished timeline immediately.
      _controller
        ..stop()
        ..value = 1.0;
    }
  }

  @override
  void didUpdateWidget(SbAnimatedTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.items, oldWidget.items) &&
        widget.items.length != oldWidget.items.length) {
      // The milestone list changed: replay the drawing animation so nodes
      // re-enter, or snap to completion under reduced motion.
      if (_reduceMotion) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A negative/NaN icon size asserted inside the SizedBox and the Icon.
    final double iconSize = widget.iconSize.isFinite && widget.iconSize > 0
        ? widget.iconSize.clamp(8.0, 200.0)
        : 30.0;
    final iconDuration = _reduceMotion
        ? Duration.zero
        : SBAnimations.slow;
    final contentDuration = _reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 400);
    final items = widget.items;

    return AnimatedBuilder(
      animation: _lineProgress,
      builder: (context, child) {
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            final isLast = index == items.length - 1;

            // Calculate when this specific item's node should appear in the overall timeline animation
            // E.g., if there are 4 items, item 0 appears at 0%, item 1 at 33%, item 2 at 66%, item 3 at 100%
            final double itemTimeSegment = items.length > 1 ? index / (items.length - 1) : 1.0;

            // Has the drawing line reached this node yet?
            final bool hasLineReached = _reduceMotion || _lineProgress.value >= itemTimeSegment;

            // If the item is marked completed data-wise, AND the animation has reached it
            final bool isActive = item.isCompleted && hasLineReached;

            return Semantics(
              label: '${item.title}. ${item.subtitle}',
              value: isActive ? 'Completed' : 'Pending',
              child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. The Timeline Node and Line column
                  SizedBox(
                    width: 60,
                    child: Column(
                      children: [
                        // The Node Icon
                        AnimatedScale(
                          scale: hasLineReached ? 1.0 : 0.0,
                          duration: iconDuration,
                          curve: Curves.elasticOut,
                          child: Container(
                            width: iconSize,
                            height: iconSize,
                            decoration: BoxDecoration(
                              color: isActive ? widget.activeColor : widget.inactiveColor.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                              boxShadow: isActive ? [
                                BoxShadow(
                                  color: widget.activeColor.withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                )
                              ] : null,
                            ),
                            child: Icon(
                              item.icon,
                              color: isActive ? Colors.white : widget.inactiveColor,
                              size: iconSize * 0.6,
                            ),
                          ),
                        ),

                        // The Connecting Line (Only draw if not the last item)
                        if (!isLast)
                          Expanded(
                            // A LayoutBuilder here used to crash the whole
                            // timeline: IntrinsicHeight cannot compute the
                            // intrinsics of a LayoutBuilder. The segment
                            // progress only depends on the animation value,
                            // so it is computed inline and painted with a
                            // fractionally sized bar instead.
                            child: Builder(
                              builder: (context) {
                                final double nextItemTimeSegment =
                                    (index + 1) / (items.length - 1);
                                double segmentProgress = 0.0;
                                if (_reduceMotion ||
                                    _lineProgress.value >= nextItemTimeSegment) {
                                  segmentProgress = 1.0; // Fully drawn
                                } else if (_lineProgress.value > itemTimeSegment) {
                                  final double range =
                                      nextItemTimeSegment - itemTimeSegment;
                                  segmentProgress =
                                      (_lineProgress.value - itemTimeSegment) /
                                      range;
                                }
                                return _TimelineSegment(
                                  progress: segmentProgress,
                                  activeColor: widget.activeColor,
                                  inactiveColor:
                                      widget.inactiveColor.withValues(alpha: 0.2),
                                  isActive:
                                      isActive && items[index + 1].isCompleted,
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),

                  // 2. The Content
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 24.0, right: 16.0),
                      child: AnimatedOpacity(
                        opacity: hasLineReached ? 1.0 : 0.0,
                        duration: contentDuration,
                        child: AnimatedSlide(
                          offset: hasLineReached ? Offset.zero : const Offset(0.1, 0),
                          duration: contentDuration,
                          curve: Curves.easeOutCubic,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4), // Align with icon center
                              Text(
                                item.title,
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isActive ? null : Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.subtitle,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TimelineSegment extends StatelessWidget {
  const _TimelineSegment({
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
    required this.isActive,
  });

  final double progress;
  final Color activeColor;
  final Color inactiveColor;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Center(
          child: SizedBox(
            width: 2,
            height: double.infinity,
            child: ColoredBox(color: inactiveColor),
          ),
        ),
        if (clamped > 0)
          Align(
            alignment: Alignment.topCenter,
            child: FractionallySizedBox(
              heightFactor: clamped,
              widthFactor: 1,
              child: Center(
                child: SizedBox(
                  width: 2,
                  height: double.infinity,
                  child: ColoredBox(
                    color: isActive ? activeColor : inactiveColor,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
