import 'package:flutter/material.dart';

/// An iOS-style segmented control: a rounded track with equal-width
/// segments and a white thumb that slides between them (250 ms, instant
/// under reduced motion) when a segment is tapped.
///
/// Tapping the already-selected segment is a no-op (no callback, no
/// animation). [initialIndex] is clamped into `0..segments.length - 1` and
/// re-clamped when the segment list shrinks; an empty list renders an inert
/// zero-width thumb instead of dividing by zero.
class SbSlidingSegmentedControl extends StatefulWidget {
  /// The segment labels, left to right.
  final List<String> segments;

  /// The index selected when the control is first built.
  final int initialIndex;

  /// Called with the new index when a different segment is tapped.
  final ValueChanged<int> onValueChanged;

  /// The control's height; defaults to `40`.
  final double height;

  /// The control's width; defaults to filling the parent.
  final double width;

  /// The track's background color; defaults to iOS light grey.
  final Color backgroundColor;

  /// The sliding thumb's color; defaults to white.
  final Color thumbColor;

  const SbSlidingSegmentedControl({
    super.key,
    required this.segments,
    required this.onValueChanged,
    this.initialIndex = 0,
    this.height = 40.0,
    this.width = double.infinity,
    this.backgroundColor = const Color(0xFFE5E5EA), // Standard iOS light grey
    this.thumbColor = Colors.white,
  });

  @override
  State<SbSlidingSegmentedControl> createState() =>
      _SbSlidingSegmentedControlState();
}

class _SbSlidingSegmentedControlState extends State<SbSlidingSegmentedControl> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = _clampIndex(widget.initialIndex);
  }

  @override
  void didUpdateWidget(SbSlidingSegmentedControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.segments.length != widget.segments.length) {
      _currentIndex = _clampIndex(_currentIndex);
    }
  }

  int _clampIndex(int index) {
    if (widget.segments.isEmpty) return 0;
    return index.clamp(0, widget.segments.length - 1);
  }

  void _onSegmentTapped(int index) {
    if (_currentIndex != index) {
      setState(() {
        _currentIndex = index;
      });
      widget.onValueChanged(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration motionDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 250);
    final int safeIndex = _clampIndex(_currentIndex);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxWidth = widget.width == double.infinity
            ? constraints.maxWidth
            : widget.width;
        // Empty segments divided to Infinity, and the thumb then used that as
        // both its width and its offset — layout asserts on a non-finite
        // constraint. Zero width keeps the bar inert until segments arrive.
        final double segmentWidth = widget.segments.isEmpty
            ? 0.0
            : (maxWidth - 4) / widget.segments.length;

        return Container(
          width: maxWidth,
          height: widget.height,
          padding: const EdgeInsets.all(2.0),
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Stack(
            children: [
              // The sliding thumb
              AnimatedPositioned(
                duration: motionDuration,
                curve: Curves.easeOutCubic,
                left: safeIndex * segmentWidth,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: widget.thumbColor,
                    borderRadius: BorderRadius.circular(6.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 1,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),

              // The text labels
              Row(
                children: List.generate(widget.segments.length, (index) {
                  final bool isSelected = safeIndex == index;

                  return Semantics(
                    button: true,
                    selected: isSelected,
                    label: widget.segments[index],
                    onTap: () => _onSegmentTapped(index),
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () => _onSegmentTapped(index),
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: segmentWidth,
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            style: TextStyle(
                              color: isSelected ? Colors.black : Colors.black54,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              fontSize: 14.0,
                            ),
                            child: Text(widget.segments[index]),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}
