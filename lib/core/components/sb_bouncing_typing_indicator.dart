import 'package:flutter/material.dart';
import 'dart:math' as math;

class SbBouncingTypingIndicator extends StatefulWidget {
  final Color bubbleColor;
  final Color dotColor;
  final double bubbleWidth;
  final double bubbleHeight;

  /// Accessibility label announced instead of the bare animation.
  final String semanticLabel;

  /// Number of dots drawn; clamped to 1..5 so the bubble never overflows.
  final int dotCount;

  const SbBouncingTypingIndicator({
    super.key,
    this.bubbleColor = const Color(0xFFE5E5EA),
    this.dotColor = const Color(0xFF8E8E93),
    this.bubbleWidth = 70.0,
    this.bubbleHeight = 40.0,
    this.semanticLabel = 'Processing',
    this.dotCount = 3,
  });

  @override
  State<SbBouncingTypingIndicator> createState() =>
      _SbBouncingTypingIndicatorState();
}

class _SbBouncingTypingIndicatorState extends State<SbBouncingTypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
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
    final dots = widget.dotCount.clamp(1, 5);
    final width = widget.bubbleWidth.isFinite && widget.bubbleWidth > 0
        ? widget.bubbleWidth
        : 0.0;
    final height = widget.bubbleHeight.isFinite && widget.bubbleHeight > 0
        ? widget.bubbleHeight
        : 0.0;
    final label = widget.semanticLabel.trim();
    return Semantics(
      label: label.isEmpty ? null : label,
      liveRegion: true,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: widget.bubbleColor,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < dots; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  _buildDot(i),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(int index) {
    final double phaseOffset = index * (math.pi / 4);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double animationValue =
            (_controller.value * 2 * math.pi) - phaseOffset;

        final double yOffset = math.sin(animationValue) * -4.0;

        final double opacity = 0.4 + ((math.sin(animationValue) + 1) / 2) * 0.6;

        return Transform.translate(
          offset: Offset(0, yOffset),
          child: Opacity(
            opacity: opacity,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: widget.dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      },
    );
  }
}
