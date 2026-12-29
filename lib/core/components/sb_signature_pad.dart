import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A touch signature pad: drag across the surface to draw ink strokes, with
/// a "Sign here" hint while empty.
///
/// [onSigned] fires once when the first stroke starts moving and
/// [onCleared] fires when [SbSignaturePadState.clear] empties the pad.
/// A non-finite or non-positive [height] falls back to the default `200`,
/// and [strokeWidth] is clamped to `1..20` so bad input can never render
/// hairline ink.
class SbSignaturePad extends StatefulWidget {
  /// The pad's height; defaults to `200`.
  final double height;

  /// The ink color; defaults to black.
  final Color strokeColor;

  /// The ink's stroke width; defaults to `4`.
  final double strokeWidth;

  /// The pad's background; defaults to near-white.
  final Color backgroundColor;

  /// Called once when the user starts drawing.
  final VoidCallback? onSigned;

  /// Called when the pad is cleared.
  final VoidCallback? onCleared;

  const SbSignaturePad({
    super.key,
    this.height = 200.0,
    this.strokeColor = Colors.black,
    this.strokeWidth = 4.0,
    this.backgroundColor = const Color(0xFFF5F5F5),
    this.onSigned,
    this.onCleared,
  });

  @override
  State<SbSignaturePad> createState() => SbSignaturePadState();
}

/// State for [SbSignaturePad], exposed so hosts can [clear] the pad
/// programmatically (e.g. from a "Clear" button outside the pad).
class SbSignaturePadState extends State<SbSignaturePad> {
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];
  bool _hasSignature = false;

  void _startStroke(Offset position) {
    setState(() {
      _currentStroke = [position];
      _strokes.add(_currentStroke);
    });
  }

  void _updateStroke(Offset position) {
    setState(() {
      _currentStroke.add(position);
      if (!_hasSignature) {
        _hasSignature = true;
        widget.onSigned?.call();
      }
    });
  }

  /// Empties all strokes and resets the signed state, then fires
  /// [SbSignaturePad.onCleared].
  void clear() {
    setState(() {
      _strokes.clear();
      _currentStroke = [];
      _hasSignature = false;
    });
    widget.onCleared?.call();
  }

  // Potential helper method for users to extract image
  // Future<ui.Image> toImage() async { ... }

  @override
  Widget build(BuildContext context) {
    // A negative/NaN height asserted inside the pad Container; a negative
    // stroke width rendered hairline ink.
    final double height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 200.0;
    final double strokeWidth = widget.strokeWidth.isFinite &&
            widget.strokeWidth > 0
        ? widget.strokeWidth.clamp(1.0, 20.0)
        : 4.0;
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(SBRadius.md),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Stack(
        children: [
          // Hint text if empty
          if (!_hasSignature)
            Center(
              child: Text(
                'Sign here',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            
          // Drawing Area
          ClipRRect(
            borderRadius: BorderRadius.circular(SBRadius.md),
            child: Listener(
              onPointerDown: (event) => _startStroke(event.localPosition),
              onPointerMove: (event) => _updateStroke(event.localPosition),
              child: CustomPaint(
                painter: _SignaturePainter(
                  strokes: _strokes,
                  strokeColor: widget.strokeColor,
                  strokeWidth: strokeWidth,
                ),
                size: Size.infinite,
              ),
            ),
          ),
          
          // Clear Button
          if (_hasSignature)
            Positioned(
              top: SBSpacing.sm,
              right: SBSpacing.sm,
              child: IconButton(
                icon: const Icon(Icons.clear_rounded, size: 20),
                onPressed: clear,
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.8),
                  foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                tooltip: 'Clear Signature',
              ),
            ),
        ],
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final Color strokeColor;
  final double strokeWidth;

  _SignaturePainter({
    required this.strokes,
    required this.strokeColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      
      final path = Path();
      path.moveTo(stroke.first.dx, stroke.first.dy);
      
      if (stroke.length == 1) {
        // Draw a dot if it's just a tap
        canvas.drawCircle(stroke.first, strokeWidth / 2, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
      } else {
        // Draw smooth lines for multiple points
        for (int i = 1; i < stroke.length; i++) {
          path.lineTo(stroke[i].dx, stroke[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) {
    // In a real app, we might optimize this to only repaint the new stroke segment
    return true; 
  }
}
