import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A scratch-to-reveal card: a [cover] painted over [child] that the user
/// erases by dragging, with the erased area cut out via a `dstOut` mask so
/// the hidden content shows through.
///
/// Once the estimated scratched area passes [scratchThreshold] of the card,
/// the cover is removed entirely and [onScratchCompleted] fires. The
/// surface is announced to screen readers as "Scratch to reveal" with a
/// drag hint; the area estimate is a rough approximation (stroke discs,
/// halved for overlap) rather than exact pixel coverage.
class SbScratchCard extends StatefulWidget {
  /// The content hidden under the cover.
  final Widget child;

  /// The scratchable cover painted on top of [child].
  final Widget cover;

  /// The diameter of the eraser stroke; defaults to `35`.
  final double strokeWidth;

  /// The fraction of the card (`0.0..1.0`) that must be scratched before it
  /// auto-reveals; defaults to `0.5`.
  final double
  scratchThreshold;

  /// Called once when the card auto-reveals; fired outside the state update
  /// so listeners that navigate or rebuild cannot re-enter it.
  final VoidCallback? onScratchCompleted;

  const SbScratchCard({
    super.key,
    required this.child,
    required this.cover,
    this.strokeWidth = 35.0,
    this.scratchThreshold = 0.5,
    this.onScratchCompleted,
  }) : assert(scratchThreshold >= 0.0 && scratchThreshold <= 1.0);

  @override
  State<SbScratchCard> createState() => _SbScratchCardState();
}

class _SbScratchCardState extends State<SbScratchCard> {
  final List<Offset?> _points = [];
  bool _isCleared = false;

  // The painter reads the SAME mutable _points list every build, so any
  // length comparison in shouldRepaint is always "same list == same list".
  // Without this counter the cached picture never refreshed and the scratch
  // strokes never appeared.
  int _paintVersion = 0;

  // To calculate threshold, we'll track the bounding box of points and compare to total area
  // This is a rough estimation for performance
  double _scratchedAreaApproximation = 0.0;

  void _addPoint(Offset? point, Size size) {
    if (_isCleared) return;

    final totalArea = size.width * size.height;
    var completed = false;
    setState(() {
      _paintVersion++;
      _points.add(point);

      // Rough estimation of scratched area
      if (point != null && totalArea > 0) {
        _scratchedAreaApproximation +=
            (math.pi * math.pow(widget.strokeWidth / 2, 2));

        // Divide by 2 to account for heavy overlap in user strokes
        if ((_scratchedAreaApproximation / 2) / totalArea >
            widget.scratchThreshold) {
          _isCleared = true;
          completed = true;
        }
      }
    });
    // Fire the callback outside setState so a listener that navigates or
    // rebuilds cannot re-enter this state update.
    if (completed) widget.onScratchCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_isCleared) {
      return widget.child;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);

        return Semantics(
          label: 'Scratch to reveal',
          hint: 'Drag across the surface to remove the cover',
          child: GestureDetector(
            onPanStart: (details) {
              _addPoint(details.localPosition, size);
            },
            onPanUpdate: (details) {
              _addPoint(details.localPosition, size);
            },
            onPanEnd: (details) {
              _addPoint(null, size);
            },
            child: Stack(
              children: [
                // 1. The hidden content
                widget.child,

                // 2. The scratchable cover using ShaderMask and CustomPainter to erase
                Positioned.fill(
                  child: ShaderMask(
                    blendMode: BlendMode.dstOut,
                    shaderCallback: (bounds) {
                      // We don't actually use the shader here for the drawing,
                      // we use a CustomPainter inside a CustomPaint which acts as the mask
                      return const LinearGradient(
                        colors: [Colors.black, Colors.black],
                      ).createShader(bounds);
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // The visual cover
                        widget.cover,

                        // The invisible erasing layer that the ShaderMask uses to cut holes
                        CustomPaint(
                          painter: _ScratchPainter(
                            points: _points,
                            strokeWidth: widget.strokeWidth,
                            version: _paintVersion,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ScratchPainter extends CustomPainter {
  final List<Offset?> points;
  final double strokeWidth;

  /// Bumped by the state on every stroke point; the points list is shared and
  /// mutated in place, so identity/length alone can never detect a change.
  final int version;

  _ScratchPainter({
    required this.points,
    required this.strokeWidth,
    required this.version,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors
          .black // This color doesn't matter, dstOut uses alpha
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..blendMode =
          BlendMode.srcOver; // Overrides the stack but gets caught by dstOut

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      } else if (points[i] != null && points[i + 1] == null) {
        // Draw a dot if they just tapped
        canvas.drawCircle(
          points[i]!,
          strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        paint.style = PaintingStyle.stroke;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ScratchPainter oldDelegate) {
    return oldDelegate.version != version ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
