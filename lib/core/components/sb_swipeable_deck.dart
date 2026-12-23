import 'package:flutter/material.dart';

class SbSwipeableDeck extends StatefulWidget {
  final List<Widget> cards;
  final double cardWidth;
  final double cardHeight;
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
