import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// A swipeable action card: dragging [child] horizontally translates it
/// (clamped to the screen width) while the background shows [leftColor]
/// with [leftAction] on the leading side or [rightColor] with [rightAction]
/// on the trailing side, the action icon scaling from 50% to 100% as it is
/// pulled out.
///
/// Releasing past [threshold] of the width — normalized while dragging — or
/// flicking faster than 1000 px/s slides the card off-screen over 300 ms
/// (ease-out-cubic), fires [onLeftSwipe] (swipe right) or [onRightSwipe]
/// (swipe left), and springs it back; even if a later gesture cancels the
/// slide, the committed action still fires. Shorter swipes spring back with
/// an ease-out-back bounce. Under reduced motion the action fires immediately
/// and the card snaps rather than sliding. Announced as "Swipe action card"
/// with custom left/right activation actions.
class SbSwipeToActionCard extends StatefulWidget {
  /// The foreground card content that slides.
  final Widget child;

  /// Widget shown on the leading side when swiping right.
  final Widget leftAction;

  /// Widget shown on the trailing side when swiping left.
  final Widget rightAction;

  /// Background color while swiping right; defaults to green.
  final Color leftColor;

  /// Background color while swiping left; defaults to red.
  final Color rightColor;

  /// Called when a swipe past the threshold is released to the right.
  final VoidCallback onLeftSwipe;

  /// Called when a swipe past the threshold is released to the left.
  final VoidCallback onRightSwipe;

  /// Fraction of the screen width that commits a swipe; defaults to 0.4 and
  /// clamps to 0-1.
  final double threshold;

  const SbSwipeToActionCard({
    super.key,
    required this.child,
    required this.leftAction,
    required this.rightAction,
    required this.onLeftSwipe,
    required this.onRightSwipe,
    this.leftColor = Colors.green,
    this.rightColor = Colors.red,
    this.threshold = 0.4, // Percentage of screen width to trigger action
  });

  @override
  State<SbSwipeToActionCard> createState() => _SbSwipeToActionCardState();
}

class _SbSwipeToActionCardState extends State<SbSwipeToActionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  double _dragOffset = 0.0;
  double _screenWidth = 0.0;
  double _animationFrom = 0.0;
  double _animationTo = 0.0;
  Curve _animationCurve = Curves.easeOutCubic;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    // One listener for the controller's lifetime. The previous code attached
    // a fresh listener through a new CurvedAnimation on every swipe, so each
    // gesture leaked another setState callback.
    _controller.addListener(() {
      if (!mounted) return;
      final t = _animationCurve.transform(_controller.value);
      setState(() {
        _dragOffset = _animationFrom + (_animationTo - _animationFrom) * t;
      });
    });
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

  void _onPanStart(DragStartDetails details) {
    if (_controller.isAnimating) _controller.stop();
    setState(() {
      _screenWidth = MediaQuery.sizeOf(context).width;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      final limit = _screenWidth <= 0 ? 0.0 : _screenWidth;
      _dragOffset = (_dragOffset + details.delta.dx).clamp(-limit, limit);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0.0;
    final double normalizedOffset = _screenWidth <= 0
        ? 0
        : _dragOffset / _screenWidth;
    final threshold = widget.threshold.isFinite
        ? widget.threshold.clamp(0.0, 1.0)
        : 0.4;

    // Check if swiped past threshold OR swiped fast enough
    if (normalizedOffset > threshold || velocity > 1000) {
      // Swiped Right
      _animateTo(_screenWidth, () {
        widget.onLeftSwipe(); // Swiping right reveals left action
        _reset();
      });
    } else if (normalizedOffset < -threshold || velocity < -1000) {
      // Swiped Left
      _animateTo(-_screenWidth, () {
        widget.onRightSwipe(); // Swiping left reveals right action
        _reset();
      });
    } else {
      // Didn't swipe far enough, snap back to center
      _reset();
    }
  }

  void _animateTo(double targetOffset, VoidCallback onComplete) {
    if (_reduceMotion) {
      // Reduced motion still performs the action, but the card snaps to its
      // target instead of sliding off-screen first.
      setState(() {
        _dragOffset = targetOffset;
      });
      onComplete();
      return;
    }

    _animationFrom = _dragOffset;
    _animationTo = targetOffset;
    _animationCurve = Curves.easeOutCubic;

    // whenCompleteOrCancel, not then: a second gesture's _onPanStart stops the
    // slide-off mid-flight, and a canceled TickerFuture never completes its
    // primary future — the committed swipe action was silently dropped. The
    // intent was already expressed at pan-end, so it fires either way.
    _controller.forward(from: 0.0).whenCompleteOrCancel(() {
      // The card can be removed by the action itself; calling setState or the
      // completion callback after disposal threw on the next frame.
      if (mounted) onComplete();
    });
  }

  void _reset() {
    if (_reduceMotion) {
      setState(() {
        _dragOffset = 0.0;
      });
      return;
    }

    _animationFrom = _dragOffset;
    _animationTo = 0.0;
    _animationCurve = Curves.easeOutBack; // Spring back physics

    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    // Calculate which background to show based on drag direction
    Color backgroundColor = Colors.transparent;
    Widget? actionWidget;
    Alignment actionAlignment = Alignment.center;

    if (_dragOffset > 0) {
      backgroundColor = widget.leftColor;
      actionWidget = widget.leftAction;
      actionAlignment = Alignment.centerLeft;
    } else if (_dragOffset < 0) {
      backgroundColor = widget.rightColor;
      actionWidget = widget.rightAction;
      actionAlignment = Alignment.centerRight;
    }

    // Scale the action icon based on how far we pulled
    final double normalizedPull = _screenWidth == 0
        ? 0
        : (_dragOffset.abs() / _screenWidth).clamp(0.0, 1.0);
    final double iconScale = 0.5 + (normalizedPull * 0.5);

    return Stack(
      children: [
        // The Background Action Layer
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Align(
                alignment: actionAlignment,
                child: Transform.scale(
                  scale: iconScale,
                  child: actionWidget ?? const SizedBox(),
                ),
              ),
            ),
          ),
        ),

        // The Foreground Draggable Card
        Semantics(
          container: true,
          label: 'Swipe action card',
          customSemanticsActions: {
            const CustomSemanticsAction(label: 'Activate left action'):
                widget.onLeftSwipe,
            const CustomSemanticsAction(label: 'Activate right action'):
                widget.onRightSwipe,
          },
          child: GestureDetector(
            onHorizontalDragStart: _onPanStart,
            onHorizontalDragUpdate: _onPanUpdate,
            onHorizontalDragEnd: _onPanEnd,
            // A competing recognizer can cancel the drag; without this the
            // card stayed frozen mid-swipe with the action colours exposed.
            onHorizontalDragCancel: _reset,
            child: Transform.translate(
              offset: Offset(_dragOffset, 0),
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: _dragOffset != 0
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : [],
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
