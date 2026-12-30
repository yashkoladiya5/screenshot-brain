import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A pull-to-refresh wrapper: dragging the [child] downward stretches a
/// blob of [liquidColor] down from the top edge (with a fading arrow), and
/// releasing past 70% of the 150 px maximum runs [onRefresh] while the blob
/// turns into an animated wave with a spinner.
///
/// The pull is tracked from scroll notifications, so it works with both
/// clamping and bouncing physics. A throwing [onRefresh] future is logged
/// and still resets the UI. Under reduced motion the refresh still runs but
/// the wave animation is skipped. [backgroundColor] defaults to the theme's
/// surface.
class SbAnimatedLiquidRefresh extends StatefulWidget {
  /// The scrollable content being pulled.
  final Widget child;

  /// The refresh task; runs once the pull passes the threshold.
  final Future<void> Function() onRefresh;

  /// Color of the liquid blob and wave; defaults to a flat blue.
  final Color liquidColor;

  /// Theme-resolved when null; a hardcoded white backdrop flashed in the
  /// dark theme during the pull.
  final Color? backgroundColor;

  const SbAnimatedLiquidRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
    this.liquidColor = const Color(0xFF3498DB),
    this.backgroundColor,
  });

  @override
  State<SbAnimatedLiquidRefresh> createState() =>
      _SbAnimatedLiquidRefreshState();
}

class _SbAnimatedLiquidRefreshState extends State<SbAnimatedLiquidRefresh>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  double _dragOffset = 0.0;
  bool _isRefreshing = false;
  final double _maxDrag = 150.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_isRefreshing) return false;

    if (notification is OverscrollNotification) {
      // Clamping physics (Android) never reports negative pixels — the pull
      // arrives as an overscroll delta instead.
      if (notification.overscroll < 0) {
        setState(() {
          _dragOffset = (_dragOffset - notification.overscroll).clamp(
            0.0,
            _maxDrag,
          );
        });
      }
    } else if (notification is ScrollUpdateNotification) {
      // Bouncing physics (iOS) drives pixels negative during the drag. Only
      // the user's drag phase counts: the release ballistic returns pixels
      // to 0 before ScrollEnd fires, so tracking those updates reset
      // _dragOffset under the threshold and pull-to-refresh never triggered.
      if (notification.dragDetails != null &&
          notification.metrics.pixels < 0) {
        setState(() {
          _dragOffset = (-notification.metrics.pixels).clamp(0.0, _maxDrag);
        });
      }
    } else if (notification is ScrollEndNotification) {
      if (_dragOffset > _maxDrag * 0.7) {
        _startRefresh();
      } else {
        setState(() {
          _dragOffset = 0.0;
        });
      }
    }
    return false;
  }

  Future<void> _startRefresh() async {
    setState(() {
      _isRefreshing = true;
      _dragOffset = _maxDrag * 0.5;
    });

    // The refresh itself still runs; only the liquid animation is skipped
    // when motion is disabled.
    if (!_reduceMotion) _controller.repeat();

    try {
      await widget.onRefresh();
    } catch (error, stack) {
      // A throwing refresh future must be reported and still reset the UI;
      // it used to escape as an unhandled async error.
      debugPrint('[SbAnimatedLiquidRefresh] refresh failed: $error\n$stack');
    } finally {
      // A throwing refresh future used to leave the spinner and the shifted
      // content stuck forever.
      if (mounted) {
        _controller.stop();
        setState(() {
          _isRefreshing = false;
          _dragOffset = 0.0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final background =
        widget.backgroundColor ?? Theme.of(context).colorScheme.surface;
    return Stack(
      children: [
        Container(
          color: background,
          width: double.infinity,
          height: double.infinity,
        ),

        if (_dragOffset > 0 || _isRefreshing)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: _LiquidPainter(
                  dragOffset: _dragOffset,
                  animationValue: _isRefreshing ? _controller.value : 0.0,
                  color: widget.liquidColor,
                  isRefreshing: _isRefreshing,
                ),
                child: SizedBox(
                  height: _dragOffset,
                  width: double.infinity,
                  child: Center(
                    child: _isRefreshing
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Icon(
                            Icons.arrow_downward,
                            color: Colors.white.withValues(
                              alpha: (_dragOffset / _maxDrag).clamp(0.0, 1.0),
                            ),
                          ),
                  ),
                ),
              );
            },
          ),

        NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: Transform.translate(
            offset: Offset(0, _dragOffset),
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

class _LiquidPainter extends CustomPainter {
  final double dragOffset;
  final double animationValue;
  final Color color;
  final bool isRefreshing;

  _LiquidPainter({
    required this.dragOffset,
    required this.animationValue,
    required this.color,
    required this.isRefreshing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(0, dragOffset * 0.5);

    if (isRefreshing) {
      // A zero-width header still samples i = 0, so the wave argument was
      // 0/0 NaN and the path was rejected before it could paint.
      final double waveSpan = size.width <= 0 ? 1.0 : size.width;
      for (double i = 0; i <= size.width; i++) {
        final wave =
            math.sin(
              (i / waveSpan * 2 * math.pi) + (animationValue * 2 * math.pi),
            ) *
            10;
        path.lineTo(i, (dragOffset * 0.5) + wave);
      }
    } else {
      final double stretch = dragOffset * 0.5;
      path.quadraticBezierTo(
        size.width / 2,
        dragOffset * 0.5 + stretch,
        size.width,
        dragOffset * 0.5,
      );
    }

    path.lineTo(size.width, 0);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter oldDelegate) {
    return oldDelegate.dragOffset != dragOffset ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.isRefreshing != isRefreshing;
  }
}
