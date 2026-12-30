import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A procedurally drawn fractal tree: [maxDepth] levels of branches sprout
/// from the bottom centre over a 2 s grow-in, each level splitting by
/// [branchAngle] and shrinking by [lengthDecay], with thickness and color
/// interpolating from [trunkColor] to [leafColor] and 3 px leaves at the
/// tips.
///
/// Dragging horizontally bends the tree like wind (clamped to ±60 degrees);
/// on release it springs back over 1 s with an elastic curve. Under reduced
/// motion the finished tree appears immediately, there is no grow-in, and
/// released bends settle without springing. A negative [maxDepth] is clamped
/// to zero to stop runaway recursion.
class SbFractalTreeGenerator extends StatefulWidget {
  /// Recursion depth of the tree; defaults to 9 and is clamped to at least
  /// zero.
  final int maxDepth;

  /// Length of the trunk in logical pixels; defaults to 120.
  final double trunkLength;

  /// Angle each pair of child branches fans out by, in radians; defaults to
  /// pi/5 (36 degrees).
  final double branchAngle;

  /// Fraction of the parent length each child branch keeps; defaults to
  /// 0.67.
  final double lengthDecay;

  /// Color of the trunk; blends toward the leaf color with height. Defaults
  /// to brown.
  final Color trunkColor;

  /// Color of the tips and leaves; defaults to green.
  final Color leafColor;

  /// Backdrop fill; defaults to near-white.
  final Color backgroundColor;

  const SbFractalTreeGenerator({
    super.key,
    this.maxDepth = 9,
    this.trunkLength = 120.0,
    this.branchAngle = math.pi / 5,
    this.lengthDecay = 0.67,
    this.trunkColor = const Color(0xFF5D4037),
    this.leafColor = const Color(0xFF4CAF50),
    this.backgroundColor = const Color(0xFFF5F5F6),
  });

  @override
  State<SbFractalTreeGenerator> createState() => _SbFractalTreeGeneratorState();
}

// Two AnimationControllers are driven through `vsync: this` (the grow-in
// controller and the per-flick wind spring), which SingleTickerProviderStateMixin
// rejects with an assertion on the second createTicker call — the first flick
// crashed the widget. TickerProviderStateMixin allows both.
class _SbFractalTreeGeneratorState extends State<SbFractalTreeGenerator> with TickerProviderStateMixin {
  late AnimationController _controller;
  AnimationController? _windController;

  // We allow the user to dynamically bend the tree using drag gestures
  double _windAngle = 0.0;

  @override
  void initState() {
    super.initState();
    // The animation controller is used to "grow" the tree when it first appears
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      // Reduced motion skips the grow-in and shows the finished tree.
      _controller
        ..stop()
        ..value = 1.0;
    }
  }

  @override
  void dispose() {
    _windController?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      // Horizontal drag bends the tree like wind
      // Details.delta.dx is mapped to radians
      _windAngle += details.delta.dx * 0.01;

      // Clamp the wind so the tree doesn't break
      _windAngle = _windAngle.clamp(-math.pi / 3, math.pi / 3);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    // Reduced motion (or no bend at all) settles the wind instantly.
    if ((MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        _windAngle == 0.0) {
      if (_windAngle != 0.0) {
        setState(() => _windAngle = 0.0);
      }
      return;
    }

    // A rapid flick–release–flick previously ran two spring controllers at
    // once, both calling setState with conflicting angles; retire the old
    // spring before arming a new one.
    _windController?.stop();
    _windController?.dispose();
    final double startAngle = _windAngle;

    final springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _windController = springController;

    Animation<double> springAnim = Tween<double>(begin: startAngle, end: 0.0).animate(
      CurvedAnimation(parent: springController, curve: Curves.elasticOut)
    );

    springAnim.addListener(() {
      if (!mounted) return;
      setState(() {
        _windAngle = springAnim.value;
      });
    });

    springController.forward().then((_) {
      if (!mounted) return;
      // Dispose only while this controller is still the current one: a newer
      // flick already stopped and disposed it in _onPanEnd, and disposing an
      // already-disposed controller throws.
      if (identical(_windController, springController)) {
        _windController = null;
        springController.dispose();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      onPanCancel: () => _onPanEnd(DragEndDetails()),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: widget.backgroundColor,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return CustomPaint(
              painter: _FractalTreePainter(
                growthProgress: _controller.value,
                windAngle: _windAngle,
                // A negative maxDepth would recurse past the depth==0 base
                // case forever (stack overflow); clamp it at the boundary.
                maxDepth: math.max(0, widget.maxDepth),
                trunkLength: widget.trunkLength,
                branchAngle: widget.branchAngle,
                lengthDecay: widget.lengthDecay,
                trunkColor: widget.trunkColor,
                leafColor: widget.leafColor,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FractalTreePainter extends CustomPainter {
  final double growthProgress;
  final double windAngle;
  final int maxDepth;
  final double trunkLength;
  final double branchAngle;
  final double lengthDecay;
  final Color trunkColor;
  final Color leafColor;

  _FractalTreePainter({
    required this.growthProgress,
    required this.windAngle,
    required this.maxDepth,
    required this.trunkLength,
    required this.branchAngle,
    required this.lengthDecay,
    required this.trunkColor,
    required this.leafColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Start drawing from the bottom center of the screen
    final Offset startPoint = Offset(size.width / 2, size.height);
    
    // We use a mathematical recursive function to draw the tree
    _drawBranch(
      canvas: canvas,
      start: startPoint,
      length: trunkLength * growthProgress, // The tree "grows" from 0 to full length
      angle: -math.pi / 2, // -90 degrees (pointing straight up)
      depth: maxDepth,
    );
  }

  void _drawBranch({
    required Canvas canvas,
    required Offset start,
    required double length,
    required double angle,
    required int depth,
  }) {
    if (depth == 0) {
      // Draw a leaf at the end of the final branches
      final Paint leafPaint = Paint()
        ..color = leafColor.withValues(alpha: 0.8)
        ..style = PaintingStyle.fill;
        
      canvas.drawCircle(start, 3.0, leafPaint);
      return;
    }

    // Thickness decreases as we go higher up the tree
    final double thickness = (depth * 1.5).clamp(1.0, 15.0);
    
    // Color interpolates from trunk to leaf as we go higher
    final double colorProgress = 1.0 - (depth / maxDepth);
    final Color branchColor = Color.lerp(trunkColor, leafColor.withValues(alpha: 0.6), colorProgress)!;

    final Paint branchPaint = Paint()
      ..color = branchColor
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;

    // The wind effect applies more strongly to the thinner branches at the top
    final double flexibility = 1.0 - (depth / maxDepth);
    final double currentAngle = angle + (windAngle * flexibility);

    // Calculate the end point of this branch using trigonometry
    final Offset end = Offset(
      start.dx + math.cos(currentAngle) * length,
      start.dy + math.sin(currentAngle) * length,
    );

    // Draw this branch
    canvas.drawLine(start, end, branchPaint);

    // If we're still growing, we stagger the child branches so they sprout sequentially
    // rather than all at once.
    final double activationThreshold = 1.0 - (depth / maxDepth);
    if (growthProgress > activationThreshold) {
      // Calculate how far along the child branch growth is
      final double childGrowthScale = (growthProgress - activationThreshold) / (1.0 - activationThreshold);
      final double childLength = length * lengthDecay * childGrowthScale.clamp(0.0, 1.0);
      
      if (childLength > 1.0) {
        // Recursive call: Draw Right Branch
        _drawBranch(
          canvas: canvas,
          start: end,
          length: childLength,
          angle: currentAngle + branchAngle,
          depth: depth - 1,
        );

        // Recursive call: Draw Left Branch
        _drawBranch(
          canvas: canvas,
          start: end,
          length: childLength,
          angle: currentAngle - branchAngle,
          depth: depth - 1,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FractalTreePainter oldDelegate) {
    // Every field the painter reads: comparing only the animated values meant
    // a colour or geometry change on the widget never reached the canvas.
    return oldDelegate.growthProgress != growthProgress ||
        oldDelegate.windAngle != windAngle ||
        oldDelegate.maxDepth != maxDepth ||
        oldDelegate.trunkLength != trunkLength ||
        oldDelegate.branchAngle != branchAngle ||
        oldDelegate.lengthDecay != lengthDecay ||
        oldDelegate.trunkColor != trunkColor ||
        oldDelegate.leafColor != leafColor;
  }
}
