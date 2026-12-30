import 'package:flutter/material.dart';
import 'dart:math' as math;

/// An interactive fluid mesh: a [columns] x [rows] grid of glowing nodes
/// (each dimension clamped to 2-200) joined by curved horizontal and
/// vertical lines, simulated at ~60 fps.
///
/// Dragging repels nearby nodes within a radius that grows with drag speed
/// (100-250 px), while spring forces pull every node back to its base
/// position, damped by friction; stretched nodes swell slightly. Node and
/// line colors are [nodeColor] and [meshColor]. Under reduced motion the
/// simulation loop stops, leaving the grid static. A fill layout expands to
/// [width] x [height].
class SbInteractiveFluidMesh extends StatefulWidget {
  /// Number of node rows; clamped to 2-200, defaults to 15.
  final int rows;

  /// Number of node columns; clamped to 2-200, defaults to 10.
  final int columns;

  /// Color of the glowing nodes and their halos; defaults to teal.
  final Color nodeColor;

  /// Color of the connecting mesh lines; defaults to translucent teal.
  final Color meshColor;

  /// Width of the mesh; defaults to filling the parent.
  final double width;

  /// Height of the mesh; defaults to filling the parent.
  final double height;

  const SbInteractiveFluidMesh({
    super.key,
    this.rows = 15,
    this.columns = 10,
    this.nodeColor = const Color(0xFF00FFCC),
    this.meshColor = const Color(0x4400FFCC),
    this.width = double.infinity,
    this.height = double.infinity,
  });

  @override
  State<SbInteractiveFluidMesh> createState() => _SbInteractiveFluidMeshState();
}

class _SbInteractiveFluidMeshState extends State<SbInteractiveFluidMesh> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  late List<List<_MeshNode>> _grid;

  // Grid dimensions sanitised: List.generate throws a RangeError on a
  // negative count and the interpolation divides by (count - 1), so 1
  // produced 0/0 NaN coordinates.
  int get _cols => widget.columns.clamp(2, 200);
  int get _rows => widget.rows.clamp(2, 200);

  /// True once the first layout pass has built the node grid. Physics ticks
  /// can arrive before then (the controller starts in didChangeDependencies),
  /// and touching a `late` grid there threw a LateError.
  bool _gridReady = false;
  
  Offset? _touchPosition;
  double _touchVelocity = 0;
  Offset _lastTouchPosition = Offset.zero;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16), // 60 FPS update loop
    )..addListener(_updatePhysics);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  void _initGrid(Size size) {
    _grid = List.generate(_cols, (col) {
      return List.generate(_rows, (row) {
        final double x = (col / (_cols - 1)) * size.width;
        final double y = (row / (_rows - 1)) * size.height;
        return _MeshNode(
          baseX: x,
          baseY: y,
          currentX: x,
          currentY: y,
        );
      });
    });
    _gridReady = true;
    if (!_reduceMotion) _controller.repeat();
  }

  void _updatePhysics() {
    if (!mounted || !_gridReady) return;
    setState(() {
      for (int col = 0; col < _cols; col++) {
        for (int row = 0; row < _rows; row++) {
          final node = _grid[col][row];
          
          // 1. Touch repulsion physics
          if (_touchPosition != null) {
            final double dx = node.currentX - _touchPosition!.dx;
            final double dy = node.currentY - _touchPosition!.dy;
            final double distance = math.sqrt(dx * dx + dy * dy);
            
            // Interaction radius depends on drag velocity
            final double radius = 100 + (_touchVelocity * 2).clamp(0.0, 150.0);
            
            if (distance < radius && distance > 0) {
              // Calculate push force (stronger when closer)
              final double force = (radius - distance) / radius;
              // Push nodes away from touch
              node.vx += (dx / distance) * force * 5.0;
              node.vy += (dy / distance) * force * 5.0;
            }
          }
          
          // 2. Spring physics pulling back to base position
          final double springForceX = (node.baseX - node.currentX) * 0.1;
          final double springForceY = (node.baseY - node.currentY) * 0.1;
          
          node.vx += springForceX;
          node.vy += springForceY;
          
          // 3. Friction
          node.vx *= 0.85;
          node.vy *= 0.85;
          
          // 4. Update position
          node.currentX += node.vx;
          node.currentY += node.vy;
        }
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final now = details.localPosition;
    final double dx = now.dx - _lastTouchPosition.dx;
    final double dy = now.dy - _lastTouchPosition.dy;
    
    setState(() {
      _touchPosition = now;
      _touchVelocity = math.sqrt(dx * dx + dy * dy);
      _lastTouchPosition = now;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Initialize grid on first build
        if (!_gridReady) {
          _initGrid(Size(constraints.maxWidth, constraints.maxHeight));
        }
        
        return GestureDetector(
          onPanDown: (details) {
            _touchPosition = details.localPosition;
            _lastTouchPosition = details.localPosition;
            _touchVelocity = 0;
          },
          onPanUpdate: _onPanUpdate,
          onPanEnd: (_) {
            _touchPosition = null;
            _touchVelocity = 0;
          },
          onPanCancel: () {
            _touchPosition = null;
            _touchVelocity = 0;
          },
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: CustomPaint(
              painter: _FluidMeshPainter(
                grid: _grid,
                columns: _cols,
                rows: _rows,
                nodeColor: widget.nodeColor,
                meshColor: widget.meshColor,
              ),
            ),
          ),
        );
      }
    );
  }
}

class _MeshNode {
  final double baseX;
  final double baseY;
  double currentX;
  double currentY;
  double vx = 0;
  double vy = 0;

  _MeshNode({
    required this.baseX,
    required this.baseY,
    required this.currentX,
    required this.currentY,
  });
}

class _FluidMeshPainter extends CustomPainter {
  final List<List<_MeshNode>> grid;
  final int columns;
  final int rows;
  final Color nodeColor;
  final Color meshColor;

  _FluidMeshPainter({
    required this.grid,
    required this.columns,
    required this.rows,
    required this.nodeColor,
    required this.meshColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..color = meshColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
      
    final Paint nodePaint = Paint()
      ..color = nodeColor
      ..style = PaintingStyle.fill;
      
    final Paint glowPaint = Paint()
      ..color = nodeColor.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final Path path = Path();

    // Draw horizontal connections
    for (int row = 0; row < rows; row++) {
      path.moveTo(grid[0][row].currentX, grid[0][row].currentY);
      for (int col = 1; col < columns; col++) {
        // Use quadratic bezier for smooth fluid-like curves between nodes
        final prev = grid[col - 1][row];
        final curr = grid[col][row];
        final midX = (prev.currentX + curr.currentX) / 2;
        final midY = (prev.currentY + curr.currentY) / 2;
        
        path.quadraticBezierTo(prev.currentX, prev.currentY, midX, midY);
        
        if (col == columns - 1) {
          path.lineTo(curr.currentX, curr.currentY);
        }
      }
    }

    // Draw vertical connections
    for (int col = 0; col < columns; col++) {
      path.moveTo(grid[col][0].currentX, grid[col][0].currentY);
      for (int row = 1; row < rows; row++) {
        final prev = grid[col][row - 1];
        final curr = grid[col][row];
        final midX = (prev.currentX + curr.currentX) / 2;
        final midY = (prev.currentY + curr.currentY) / 2;
        
        path.quadraticBezierTo(prev.currentX, prev.currentY, midX, midY);
        
        if (row == rows - 1) {
          path.lineTo(curr.currentX, curr.currentY);
        }
      }
    }

    // Draw all lines at once for performance
    canvas.drawPath(path, linePaint);

    // Draw nodes
    for (int col = 0; col < columns; col++) {
      for (int row = 0; row < rows; row++) {
        final node = grid[col][row];
        // Calculate stretch for dynamic sizing
        final double dx = node.currentX - node.baseX;
        final double dy = node.currentY - node.baseY;
        final double stretch = math.sqrt(dx * dx + dy * dy);
        
        // Nodes grow slightly when stretched
        final double radius = 3.0 + (stretch * 0.05).clamp(0.0, 4.0);
        
        canvas.drawCircle(Offset(node.currentX, node.currentY), radius * 2, glowPaint);
        canvas.drawCircle(Offset(node.currentX, node.currentY), radius, nodePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FluidMeshPainter oldDelegate) {
    return true; // Always repainting due to physics loop
  }
}
