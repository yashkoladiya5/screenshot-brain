import 'package:flutter/material.dart';

/// A swipeable card deck: the last card in [cards] sits on top while cards
/// behind it peek out below — offset [offsetFactor] px per depth and scaled
/// down 5% per level with shadows and 20 px radius — and swiping the top
/// card horizontally rotates it to the back of the deck over 300 ms
/// (ease-out-cubic; instant under reduced motion).
///
/// The deck wraps around indefinitely. Changing [cards] resets the deck into
/// the new list; an empty list renders nothing. The box is [cardWidth] wide
/// and [cardHeight] plus the depth stack tall, with non-positive or
/// non-finite dimensions falling back to 300x400. Announced to screen
/// readers as "Card deck, N cards. Swipe to cycle."
class SbSwipeableDeck extends StatefulWidget {
  /// The cards in the deck; the last one is on top initially.
  final List<Widget> cards;

  /// Width of each card; defaults to 300 and falls back to 300 when invalid.
  final double cardWidth;

  /// Height of each card; defaults to 400 and falls back to 400 when
  /// invalid.
  final double cardHeight;

  /// Vertical step per card behind the top one; defaults to 15.
  final double offsetFactor;

  const SbSwipeableDeck({
    super.key,
    required this.cards,
    this.cardWidth = 300.0,
    this.cardHeight = 400.0,
    this.offsetFactor = 15.0,
  });

  @override
  State<SbSwipeableDeck> createState() => _SbSwipeableDeckState();
}

class _SbSwipeableDeckState extends State<SbSwipeableDeck> {
  /// Sanitized card dimensions: negative sizes asserted inside the card
  /// Containers.
  double get _safeCardWidth =>
      widget.cardWidth.isFinite && widget.cardWidth > 0
      ? widget.cardWidth
      : 300.0;
  double get _safeCardHeight =>
      widget.cardHeight.isFinite && widget.cardHeight > 0
      ? widget.cardHeight
      : 400.0;
  late List<Widget> _currentCards;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _currentCards = List.from(widget.cards);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(SbSwipeableDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cards != oldWidget.cards) {
      _currentCards = List.from(widget.cards);
    }
  }

  void _onSwipe(DismissDirection direction) {
    setState(() {
      final frontCard = _currentCards.removeLast();
      _currentCards.insert(0, frontCard);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_currentCards.isEmpty) return const SizedBox();

    return Semantics(
      container: true,
      label: 'Card deck, ${_currentCards.length} cards. Swipe to cycle.',
      child: SizedBox(
      width: _safeCardWidth,
      height: _safeCardHeight + (widget.cards.length * widget.offsetFactor),
      child: Stack(
        alignment: Alignment.topCenter,
        children: List.generate(_currentCards.length, (index) {
          final int reverseIndex = _currentCards.length - 1 - index;

          final double topOffset = reverseIndex * widget.offsetFactor;
          final double scale = 1.0 - (reverseIndex * 0.05);

          final Widget cardContent = Transform.scale(
            scale: scale,
            alignment: Alignment.bottomCenter,
            child: Container(
              width: _safeCardWidth,
              height: _safeCardHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 10.0,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20.0),
                child: _currentCards[index],
              ),
            ),
          );

          if (index == _currentCards.length - 1) {
            return Positioned(
              top: topOffset,
              child: Dismissible(
                // A fresh UniqueKey every build reset an in-flight swipe and
                // detached the dismissible state from the card it belongs to.
                key: ObjectKey(_currentCards[index]),
                direction: DismissDirection.horizontal,
                onDismissed: _onSwipe,
                child: cardContent,
              ),
            );
          } else {
            return AnimatedPositioned(
              // Reduced motion repositions the deck instantly instead of
              // gliding cards down a notch.
              duration: _reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              top: topOffset,
              child: cardContent,
            );
          }
        }),
      ),
      ),
    );
  }
}
