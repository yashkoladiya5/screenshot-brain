import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// A swipeable card stack: [cards] are stacked with the first on top, and
/// dragging the top card tilts it by drag distance relative to the width.
///
/// A release past 40% of the width or 1000 px/s flies the card off screen
/// over 300 ms (ease-out) and calls [onSwipe] with the removed card's
/// original index and whether the swipe went right; clearing the stack calls
/// [onStackEmpty]. Shorter drags spring the card back with an elastic curve.
/// Background cards sit 5% smaller and 15 px lower per level and rise toward
/// the top as it is dragged. Under reduced motion swipes dismiss instantly
/// and snaps are instant. An empty stack shows "No more cards". Changing
/// [cards] rebuilds the stack, and non-finite or non-positive dimensions
/// fall back to 300x400.
class SbInteractiveCardStack extends StatefulWidget {
  /// The cards, front to back; must not be empty.
  final List<Widget> cards;

  /// Called with the swiped card's index and whether the swipe went right.
  final Function(int, bool)? onSwipe;

  /// Called once the last card has been swiped away.
  final VoidCallback? onStackEmpty;

  /// Width of each card; defaults to 300.
  final double cardWidth;

  /// Height of each card; defaults to 400.
  final double cardHeight;

  const SbInteractiveCardStack({
    super.key,
    required this.cards,
    this.onSwipe,
    this.onStackEmpty,
    this.cardWidth = 300.0,
    this.cardHeight = 400.0,
  }) : assert(cards.length > 0);

  @override
  State<SbInteractiveCardStack> createState() => _SbInteractiveCardStackState();
}

class _SbInteractiveCardStackState extends State<SbInteractiveCardStack>
    with SingleTickerProviderStateMixin {
  late List<Widget> _currentCards;

  Offset _dragOffset = Offset.zero;
  bool _isDragging = false;
  double _dragAngle = 0.0;

  late AnimationController _snapController;
  late Animation<Offset> _snapAnimation;
  late Animation<double> _angleAnimation;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    // Reverse the list so the first item visually appears on top of the stack
    _currentCards = List.from(widget.cards.reversed);

    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(SbInteractiveCardStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cards != oldWidget.cards) {
      _currentCards = List.from(widget.cards.reversed);
    }
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  /// Sanitized card dimensions: a zero cardWidth divided to NaN in the
  /// drag-angle maths, and negative sizes asserted in the card boxes.
  double get _safeCardWidth => widget.cardWidth.isFinite && widget.cardWidth > 0
      ? widget.cardWidth
      : 300.0;
  double get _safeCardHeight =>
      widget.cardHeight.isFinite && widget.cardHeight > 0
      ? widget.cardHeight
      : 400.0;

  void _onPanStart(DragStartDetails details) {
    if (_currentCards.isEmpty) return;
    if (_snapController.isAnimating) _snapController.stop();
    setState(() {
      _isDragging = true;
      _dragOffset = Offset.zero;
      _dragAngle = 0.0;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_currentCards.isEmpty) return;
    setState(() {
      _dragOffset += details.delta;
      // Rotate card slightly based on X drag distance
      _dragAngle = (_dragOffset.dx / _safeCardWidth) * 0.2;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_currentCards.isEmpty) return;
    setState(() {
      _isDragging = false;
    });

    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double escapeThreshold = _safeCardWidth * 0.4;

    // Check if swiped far enough or fast enough
    if (_dragOffset.dx.abs() > escapeThreshold ||
        details.velocity.pixelsPerSecond.dx.abs() > 1000) {
      // Swiped away!
      final bool isRightSwipe =
          _dragOffset.dx > 0 || details.velocity.pixelsPerSecond.dx > 1000;

      // Calculate offscreen endpoint
      final double endX = isRightSwipe ? screenWidth : -screenWidth;
      final double endY =
          _dragOffset.dy + (details.velocity.pixelsPerSecond.dy * 0.3);

      if (_reduceMotion) {
        // Reduced motion dismisses instantly: same callbacks, no flight.
        final removedIndex = widget.cards.length - _currentCards.length;
        setState(() {
          _currentCards.removeLast();
          _dragOffset = Offset.zero;
          _dragAngle = 0.0;
        });
        widget.onSwipe?.call(removedIndex, isRightSwipe);
        if (_currentCards.isEmpty) {
          widget.onStackEmpty?.call();
        }
        return;
      }

      _snapAnimation =
          Tween<Offset>(begin: _dragOffset, end: Offset(endX, endY)).animate(
            CurvedAnimation(parent: _snapController, curve: Curves.easeOut),
          );

      _angleAnimation =
          Tween<double>(
            begin: _dragAngle,
            end: isRightSwipe ? 0.5 : -0.5,
          ).animate(
            CurvedAnimation(parent: _snapController, curve: Curves.easeOut),
          );

      // The swipe-away branch never armed the animation listener, so the
      // card teleported instead of flying out. Attach it like the snap-back
      // branch does. A second gesture's _onPanStart stops the controller
      // mid-flight; a canceled TickerFuture never completes, so the cleanup
      // and the committed removal must run via whenCompleteOrCancel.
      _attachSnapListener();
      _snapController.forward(from: 0.0).whenCompleteOrCancel(() {
        _detachSnapListener();
        if (!mounted) return;
        // Remove the top card (which is the last in the list)
        final removedIndex = widget.cards.length - _currentCards.length;
        setState(() {
          _currentCards.removeLast();
          _dragOffset = Offset.zero;
          _dragAngle = 0.0;
        });

        widget.onSwipe?.call(removedIndex, isRightSwipe);

        if (_currentCards.isEmpty) {
          widget.onStackEmpty?.call();
        }
      });
    } else {
      // Snap back to center
      _snapAnimation = Tween<Offset>(begin: _dragOffset, end: Offset.zero)
          .animate(
            CurvedAnimation(parent: _snapController, curve: Curves.elasticOut),
          );

      _angleAnimation = Tween<double>(begin: _dragAngle, end: 0.0).animate(
        CurvedAnimation(parent: _snapController, curve: Curves.elasticOut),
      );

      if (_reduceMotion) {
        setState(() {
          _dragOffset = Offset.zero;
          _dragAngle = 0.0;
        });
        return;
      }
      _attachSnapListener();
      _snapController.forward(from: 0.0).whenCompleteOrCancel(() {
        _detachSnapListener();
      });
    }
  }

  // A quick double-swipe used to attach the snap listener twice (the first
  // flight's cleanup never ran when a new gesture canceled it), so every tick
  // fired setState twice. The flag keeps exactly one attachment alive.
  bool _snapListenerAttached = false;

  void _attachSnapListener() {
    if (_snapListenerAttached) return;
    _snapListenerAttached = true;
    _snapController.addListener(_updateSnapState);
  }

  void _detachSnapListener() {
    if (!_snapListenerAttached) return;
    _snapListenerAttached = false;
    _snapController.removeListener(_updateSnapState);
  }

  void _updateSnapState() {
    if (!mounted) return;
    setState(() {
      _dragOffset = _snapAnimation.value;
      _dragAngle = _angleAnimation.value;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_currentCards.isEmpty) {
      return SizedBox(
        width: _safeCardWidth,
        height: _safeCardHeight,
        child: const Center(child: Text('No more cards')),
      );
    }

    return SizedBox(
      width: _safeCardWidth,
      height: _safeCardHeight,
      child: Stack(
        alignment: Alignment.center,
        children: _currentCards.asMap().entries.map((entry) {
          final int idx = entry.key;
          final Widget card = entry.value;

          final bool isTopCard = idx == _currentCards.length - 1;

          // Background cards scale down and shift down slightly
          final int depthIndex = _currentCards.length - 1 - idx;

          // Calculate scale and translation for background cards
          double scale = 1.0;
          double translateY = 0.0;

          if (!isTopCard) {
            // As top card is dragged, the next card scales up to become the new top card
            // A zero cardWidth divided to Infinity, and clamp only rejects
            // values above 1.0 once they are finite - Infinity clamps to 1.0
            // but NaN from 0/0 does not, so the neighbour cards tilted by a
            // NaN scale and translation.
            final dragSpan = _safeCardWidth * 0.5;
            final double dragPercent =
                (_dragOffset.dx.abs() / (dragSpan <= 0 ? 1.0 : dragSpan)).clamp(
                  0.0,
                  1.0,
                );

            // Current depth offset minus the progress of the top card dragging away
            final double effectiveDepth = math.max(
              0.0,
              depthIndex - dragPercent,
            );

            scale = 1.0 - (effectiveDepth * 0.05);
            translateY = effectiveDepth * 15.0;
          }

          // Apply drag transformations only to the top card
          final Offset offset = isTopCard ? _dragOffset : Offset(0, translateY);
          final double angle = isTopCard ? _dragAngle : 0.0;

          Widget positionedCard = Transform.translate(
            offset: offset,
            child: Transform.rotate(
              angle: angle,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: _safeCardWidth,
                  height: _safeCardHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(SBRadius.xl),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.1 + (isTopCard ? 0.1 : 0.0),
                        ),
                        blurRadius: isTopCard && _isDragging ? 20 : 10,
                        spreadRadius: 1,
                        offset: Offset(0, isTopCard && _isDragging ? 10 : 5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(SBRadius.xl),
                    child: card,
                  ),
                ),
              ),
            ),
          );

          if (isTopCard) {
            return GestureDetector(
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: positionedCard,
            );
          }

          return positionedCard;
        }).toList(),
      ),
    );
  }
}
