import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A pull-to-refresh wrapper: dragging the scrollable [child] down reveals
/// an organic [liquidColor] wave pool whose height tracks the pull (halved
/// on both clamping and bouncing physics) with a rotating spinner fading in
/// as it fills; releasing past 80% of [height] extends the pool to full and
/// runs [onRefresh], snapping back elastically afterwards — even when the
/// future throws (the error is logged, not rethrown).
///
/// The pool sits on a [backgroundColor] panel (default the theme's surface)
/// and the wave wobbles on a loop whose period is 1500 ms divided by
/// [animSpeedFactor] (non-positive or non-finite falls back to 1.0). Under
/// reduced motion the ambient wobble freezes while the gesture still works.
/// A non-finite or non-positive [height] renders as zero.
class SbOrganicRefreshIndicator extends StatefulWidget {
  /// The scrollable content that gets pulled.
  final Widget child;

  /// The refresh task; runs once the pull passes the threshold.
  final Future<void> Function() onRefresh;

  /// Color of the liquid pool; defaults to blue.
  final Color liquidColor;

  /// Theme-resolved when null.
  final Color? backgroundColor;
  final double height;
  final double animSpeedFactor;

  const SbOrganicRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
    this.liquidColor = const Color(0xFF3498DB),
    this.backgroundColor,
    this.height = 120.0,
    this.animSpeedFactor = 2.0,
  });

  @override
  State<SbOrganicRefreshIndicator> createState() =>
      _SbOrganicRefreshIndicatorState();
}

class _SbOrganicRefreshIndicatorState extends State<SbOrganicRefreshIndicator>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  late AnimationController _pullController;
  bool _reduceMotion = false;

  double _pullDistance = 0.0;
  bool _isRefreshing = false;
  Animation<double>? _pullAnimation;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      // animSpeedFactor is public: zero divided to Infinity, whose round()
      // throws UnsupportedError from initState and took the whole scroll view
      // down with it.
      duration: Duration(
        milliseconds:
            (1500 /
                    math.max(
                      0.01,
                      widget.animSpeedFactor.isFinite &&
                              widget.animSpeedFactor > 0
                          ? widget.animSpeedFactor
                          : 1.0,
                    ))
                .round(),
      ),
    )..repeat();

    _pullController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 300),
        )..addListener(() {
          if (!mounted) return;
          final animation = _pullAnimation;
          if (animation == null) return;
          setState(() {
            _pullDistance = animation.value;
          });
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // The pull-to-refresh gesture and its progress still work; only the
      // ambient wobble is frozen.
      _waveController
        ..stop()
        ..value = 0.5;
    } else if (!_waveController.isAnimating) {
      _waveController.repeat();
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    _pullController.dispose();
    super.dispose();
  }

  double get _height =>
      widget.height.isFinite && widget.height > 0 ? widget.height : 0.0;

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_isRefreshing) return false;

    if (notification is OverscrollNotification) {
      // Clamping physics (Android) reports the pull as an overscroll delta
      // rather than negative scroll pixels.
      if (notification.overscroll < 0) {
        setState(() {
          _pullDistance = (_pullDistance - notification.overscroll * 0.5)
              .clamp(0.0, _height);
        });
      }
    } else if (notification is ScrollUpdateNotification) {
      // Only the user's drag phase counts: the release ballistic returns
      // pixels to 0 before ScrollEnd, which shrank _pullDistance under the
      // threshold and made pull-to-refresh never trigger.
      if (notification.dragDetails != null) {
        if (notification.metrics.pixels < 0) {
          setState(() {
            _pullDistance = (notification.metrics.pixels.abs() * 0.5).clamp(
              0.0,
              _height,
            );
          });
        } else if (_pullDistance > 0) {
          setState(() {
            _pullDistance = 0.0;
          });
        }
      }
    } else if (notification is ScrollEndNotification) {
      final targetHeight = _height;
      if (_pullDistance >= targetHeight * 0.8) {
        _triggerRefresh();
      } else {
        _snapBack();
      }
    }
    return false;
  }

  Future<void> _triggerRefresh() async {
    setState(() {
      _isRefreshing = true;
    });

    _pullController.duration = const Duration(milliseconds: 200);

    _pullAnimation = Tween<double>(begin: _pullDistance, end: _height).animate(
      CurvedAnimation(parent: _pullController, curve: Curves.easeOutCubic),
    );

    await _pullController.forward(from: 0.0);
    if (!mounted) return;

    try {
      await widget.onRefresh();
    } catch (error, stack) {
      // A throwing refresh callback must still reset the indicator and
      // must not escape as an unhandled async error.
      debugPrint('[SbOrganicRefreshIndicator] refresh failed: $error\n$stack');
    } finally {
      if (mounted) {
        await _snapBack();
        if (mounted) {
          setState(() {
            _isRefreshing = false;
          });
        }
      }
    }
  }

  Future<void> _snapBack() async {
    _pullController.duration = const Duration(milliseconds: 400);

    _pullAnimation = Tween<double>(begin: _pullDistance, end: 0.0).animate(
      CurvedAnimation(parent: _pullController, curve: Curves.elasticOut),
    );

    await _pullController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final height = _height;
    final background =
        widget.backgroundColor ?? Theme.of(context).colorScheme.surface;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: height,
          child: Container(color: background),
        ),

        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _pullDistance,
          child: AnimatedBuilder(
            animation: _waveController,
            builder: (context, child) {
              return CustomPaint(
                painter: _LiquidWavePainter(
                  animationValue: _waveController.value,
                  color: widget.liquidColor,
                  waveHeight:
                      (_pullDistance / (height <= 0 ? 1.0 : height)) * 20.0,
                ),
              );
            },
          ),
        ),

        if (_pullDistance > 0)
          Positioned(
            top: (_pullDistance / 2) - 15,
            left: MediaQuery.sizeOf(context).width / 2 - 15,
            child: Opacity(
              // A zero height - the obvious way to hide the indicator - divided
              // the pull distance to NaN, and clamp lets NaN through unchanged,
              // so Opacity got a NaN value and asserted on every frame.
              opacity: (_pullDistance / (height <= 0 ? 1.0 : height)).clamp(
                0.0,
                1.0,
              ),
              child: Transform.rotate(
                angle: _pullDistance * 0.05,
                child: Semantics(
                  liveRegion: true,
                  label: _isRefreshing ? 'Refreshing' : 'Release to refresh',
                  child: const Icon(
                    Icons.refresh,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ),
          ),

        NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: Transform.translate(
            offset: Offset(0, _pullDistance),
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

class _LiquidWavePainter extends CustomPainter {
  final double animationValue;
  final Color color;
  final double waveHeight;

  _LiquidWavePainter({
    required this.animationValue,
    required this.color,
    required this.waveHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, 0);

    // Same zero-width sample as the other wave painters: i = 0 divided by a
    // zero width is NaN, and the wave height multiplied by NaN stays NaN.
    final double waveSpan = size.width <= 0 ? 1.0 : size.width;
    for (double i = 0; i <= size.width; i++) {
      final wave1 =
          math.sin(
            (i / waveSpan * 2 * math.pi) + (animationValue * 2 * math.pi),
          ) *
          waveHeight;
      final wave2 =
          math.cos(
            (i / waveSpan * 3 * math.pi) + (animationValue * 4 * math.pi),
          ) *
          (waveHeight * 0.5);

      path.lineTo(i, size.height + wave1 + wave2);
    }

    path.lineTo(size.width, 0);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.color != color ||
        oldDelegate.waveHeight != waveHeight;
  }
}
