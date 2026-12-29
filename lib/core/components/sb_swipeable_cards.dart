import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A stack of swipeable cards (Tinder-style): the top card tilts as it is
/// dragged and flies off screen — or snaps back elastically — once the drag
/// passes 30% of the screen width or a fast flick (800 px/s) commits it.
///
/// Each committed swipe reports the card's index and [SwipeDirection] via
/// [onSwiped] and advances the stack; when the last card leaves,
/// [onStackEmpty] fires and an "All caught up!" placeholder replaces the
/// stack. The stack is announced as "Card N of M. Swipe left or right."
/// Under reduced motion swipes and snap-backs settle instantly with the
/// same callbacks and bookkeeping.
class SbSwipeableCards extends StatefulWidget {
  /// The cards to stack, bottom to top.
  final List<Widget> cards;

  /// Called with the swiped card's index and direction when a swipe
  /// commits.
  final Function(int, SwipeDirection)? onSwiped;

  /// Called once the last card has been swiped away.
  final VoidCallback? onStackEmpty;

  const SbSwipeableCards({
    super.key,
    required this.cards,
    this.onSwiped,
    this.onStackEmpty,
  });

  @override
  State<SbSwipeableCards> createState() => _SbSwipeableCardsState();
}

/// The horizontal direction a card was swiped.
enum SwipeDirection {
  /// Swiped toward the left edge.
  left,

  /// Swiped toward the right edge.
  right,
}

class _SbSwipeableCardsState extends State<SbSwipeableCards>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Offset _dragOffset = Offset.zero;
  double _dragAngle = 0.0;
  bool _isDragging = false;
  bool _reduceMotion = false;

  // Track the index of the top card
  int _currentIndex = 0;

  // Track swipe out animation
  Offset _swipeOutOffset = Offset.zero;
  double _swipeOutAngle = 0.0;
  Animation<Offset>? _offsetAnimation;
  Animation<double>? _angleAnimation;
  bool _isSwipingOut = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    // A single listener for the controller's lifetime. The old code attached
    // a fresh pair of listeners on every swipe and never removed them, so
    // after N swipes every frame called setState N times.
    _controller.addListener(() {
      final offset = _offsetAnimation;
      final angle = _angleAnimation;
      if (offset == null || angle == null || !mounted) return;
      setState(() {
        if (_isSwipingOut) {
          _swipeOutOffset = offset.value;
          _swipeOutAngle = angle.value;
        } else {
          _dragOffset = offset.value;
          _dragAngle = angle.value;
        }
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant SbSwipeableCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cards != oldWidget.cards) {
      _controller.stop();
      _currentIndex = 0;
      _dragOffset = Offset.zero;
      _dragAngle = 0.0;
      _swipeOutOffset = Offset.zero;
      _swipeOutAngle = 0.0;
      _isSwipingOut = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPanStart(DragStartDetails details) {
    if (_currentIndex >= widget.cards.length) return;
    _controller.stop();
    setState(() {
      _isDragging = true;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_currentIndex >= widget.cards.length) return;

    setState(() {
      _dragOffset += details.delta;
      // Calculate angle based on how far it's dragged horizontally
      // Dragging right tilts it right, dragging left tilts it left
      _dragAngle =
          (_dragOffset.dx / MediaQuery.sizeOf(context).width) * (math.pi / 8);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_currentIndex >= widget.cards.length) return;

    setState(() {
      _isDragging = false;
    });

    final screenWidth = MediaQuery.sizeOf(context).width;
    final velocityX = details.velocity.pixelsPerSecond.dx;

    // Threshold to swipe away is 30% of screen width or a fast flick
    if (_dragOffset.dx > screenWidth * 0.3 || velocityX > 800) {
      _swipeAway(SwipeDirection.right, screenWidth);
    } else if (_dragOffset.dx < -screenWidth * 0.3 || velocityX < -800) {
      _swipeAway(SwipeDirection.left, screenWidth);
    } else {
      _snapBack();
    }
  }

  void _swipeAway(SwipeDirection direction, double screenWidth) {
    if (_reduceMotion) {
      // Reduced motion dismisses immediately: the callback and bookkeeping
      // run exactly like the animated path, just without the flight.
      if (widget.onSwiped != null) {
        widget.onSwiped!(_currentIndex, direction);
      }
      setState(() {
        _currentIndex++;
        _dragOffset = Offset.zero;
        _dragAngle = 0.0;
        _isDragging = false;
      });
      if (_currentIndex >= widget.cards.length && widget.onStackEmpty != null) {
        widget.onStackEmpty!();
      }
      return;
    }

    // Calculate final offset well off screen
    final endX = direction == SwipeDirection.right
        ? screenWidth * 1.5
        : -screenWidth * 1.5;
    final endY =
        _dragOffset.dy + (_dragOffset.dy > 0 ? 200.0 : -200.0); // Keep momentum

    final animOffset = Tween<Offset>(
      begin: _dragOffset,
      end: Offset(endX, endY),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    final endAngle = direction == SwipeDirection.right
        ? math.pi / 4
        : -math.pi / 4;
    final animAngle = Tween<double>(
      begin: _dragAngle,
      end: endAngle,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _isSwipingOut = true;
    _offsetAnimation = animOffset;
    _angleAnimation = animAngle;

    // whenCompleteOrCancel, not then: a new gesture's _onPanStart stops the
    // controller mid-flight, and a canceled TickerFuture never completes —
    // the committed swipe was dropped and the card never advanced.
    _controller.forward(from: 0.0).whenCompleteOrCancel(() {
      if (!mounted) return;
      if (widget.onSwiped != null) {
        widget.onSwiped!(_currentIndex, direction);
      }

      setState(() {
        _currentIndex++;
        _dragOffset = Offset.zero;
        _dragAngle = 0.0;
        _swipeOutOffset = Offset.zero;
        _swipeOutAngle = 0.0;
        _isSwipingOut = false;
        _offsetAnimation = null;
        _angleAnimation = null;
      });

      if (_currentIndex >= widget.cards.length && widget.onStackEmpty != null) {
        widget.onStackEmpty!();
      }
    });
  }

  void _snapBack() {
    if (_reduceMotion) {
      // Settle instantly under reduced motion; no elastic wobble.
      setState(() {
        _dragOffset = Offset.zero;
        _dragAngle = 0.0;
      });
      return;
    }
    final animOffset = Tween<Offset>(
      begin: _dragOffset,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    final animAngle = Tween<double>(
      begin: _dragAngle,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _isSwipingOut = false;
    _offsetAnimation = animOffset;
    _angleAnimation = animAngle;
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    if (_currentIndex >= widget.cards.length) {
      return const Center(
        child: Text("All caught up!", style: TextStyle(color: Colors.grey)),
      );
    }

    return Semantics(
      container: true,
      label:
          'Card ${_currentIndex + 1} of ${widget.cards.length}. '
          'Swipe left or right.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            alignment: Alignment.center,
            children: [
              // Render the cards in reverse order so the top one is last in the Stack
              for (int i = widget.cards.length - 1; i >= _currentIndex; i--)
                _buildCard(
                  index: i,
                  isTopCard: i == _currentIndex,
                  constraints: constraints,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCard({
    required int index,
    required bool isTopCard,
    required BoxConstraints constraints,
  }) {
    // Determine offset and scale based on its depth in the stack
    final int depth = index - _currentIndex;

    // Only show top 3 cards for performance and visuals
    if (depth > 2) return const SizedBox.shrink();

    // Calculate stationary stack effects
    // Each card down the stack is slightly smaller and lower
    final double scale = 1.0 - (depth * 0.05);
    final double yOffset = depth * 20.0;

    // If it's the top card, apply drag/swipe transforms
    Offset currentOffset = isTopCard
        ? (_controller.isAnimating && !_isDragging
              ? _swipeOutOffset
              : _dragOffset)
        : Offset.zero;
    double currentAngle = isTopCard
        ? (_controller.isAnimating && !_isDragging
              ? _swipeOutAngle
              : _dragAngle)
        : 0.0;

    // If not top card, apply depth offset
    if (!isTopCard) {
      currentOffset = Offset(0, yOffset);
    }

    return Positioned(
      child: IgnorePointer(
        ignoring: !isTopCard, // Only top card receives touch
        child: GestureDetector(
          onPanStart: isTopCard ? _onPanStart : null,
          onPanUpdate: isTopCard ? _onPanUpdate : null,
          onPanEnd: isTopCard ? _onPanEnd : null,
          child: Transform.translate(
            offset: currentOffset,
            child: Transform.rotate(
              angle: currentAngle,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: constraints.maxWidth * 0.9,
                  height: constraints.maxHeight * 0.8,
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        spreadRadius: 2,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: widget.cards[index],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
