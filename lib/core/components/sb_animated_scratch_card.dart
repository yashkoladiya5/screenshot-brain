import 'package:flutter/material.dart';

class SbAnimatedScratchCard extends StatefulWidget {
  final Widget child;
  final Widget overlay;
  final double width;
  final double height;
  final double brushSize;

  const SbAnimatedScratchCard({
    super.key,
    required this.child,
    required this.overlay,
    this.width = 300.0,
    this.height = 150.0,
    this.brushSize = 30.0,
  });

  @override
  State<SbAnimatedScratchCard> createState() => _SbAnimatedScratchCardState();
}

class _SbAnimatedScratchCardState extends State<SbAnimatedScratchCard> {
  final List<Offset> _points = [];
  double _brushSize = 30.0;

  // The painter receives the SAME mutable _points list every build, so the
  // length comparison in shouldRepaint is always "same list == same list"
  // and the cached picture never refreshed — strokes never appeared. This
  // counter changes on every accepted point and drives the repaint instead.
  int _paintVersion = 0;

  static const int _maxPoints = 2000;

  @override
  void didUpdateWidget(covariant SbAnimatedScratchCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new prize/overlay is a new card; strokes from the old one must not
    // punch holes through the fresh cover.
    if (widget.overlay != oldWidget.overlay ||
        widget.child != oldWidget.child) {
      _points.clear();
      // Bumped so the cleared cover actually repaints: the length check on
      // the shared list cannot see the change on its own.
      _paintVersion++;
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final pos = details.localPosition;
    // A NaN position (synthetic drag events) would poison the whole stroke
    // list and blank the cover in one frame.
    if (!pos.dx.isFinite || !pos.dy.isFinite) return;
    if (_points.length >= _maxPoints) return;
    setState(() {
      _paintVersion++;
      _points.add(pos);
    });
  }

  void _onPanStart(DragStartDetails details) {
    final pos = details.localPosition;
    if (!pos.dx.isFinite || !pos.dy.isFinite) return;
    setState(() {
      _paintVersion++;
      _points.add(pos);
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    // A zero/negative brush would paint hairlines; a huge one erases the
    // entire card on the first touch.
    _brushSize = widget.brushSize.isFinite
        ? widget.brushSize.clamp(5.0, 120.0)
        : 30.0;
    return Semantics(
      label: 'Scratch card',
      hint: 'Drag across the surface to reveal the content',
      child: SizedBox(
        width: width,
        height: height,
        child: GestureDetector(
          onPanStart: _onPanStart,
          onPanUpdate: _onPanUpdate,
          child: Stack(
            children: [
              SizedBox(
                width: width,
                height: height,
                child: widget.child,
              ),

              ClipRect(
                child: CustomPaint(
                  size: Size(width, height),
                  foregroundPainter: _ScratchPainter(
                    points: _points,
                    brushSize: _brushSize,
                    version: _paintVersion,
                  ),
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: widget.overlay,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScratchPainter extends CustomPainter {
  final List<Offset> points;
  final double brushSize;

  /// Bumped by the state on every accepted stroke point; identity/length of
  /// the shared list can never detect a change on its own.
  final int version;

  _ScratchPainter({
    required this.points,
    required this.brushSize,
    required this.version,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Rect.fromLTWH(0, 0, size.width, size.height), Paint());

    final Paint eraser = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.transparent
      ..strokeWidth = brushSize
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length - 1; i++) {
      if ((points[i] - points[i + 1]).distance > 50) {
        canvas.drawCircle(
          points[i],
          brushSize / 2,
          eraser..style = PaintingStyle.fill,
        );
        continue;
      }
      canvas.drawLine(points[i], points[i + 1], eraser);
    }

    if (points.isNotEmpty) {
      canvas.drawCircle(
        points.last,
        brushSize / 2,
        eraser..style = PaintingStyle.fill,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScratchPainter oldDelegate) {
    return oldDelegate.version != version ||
        oldDelegate.brushSize != brushSize;
  }
}
