import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A morphing card deck: tapping the deck fans [cards] out into an
/// over-shoulder arc over 600 ms with an ease-out-back curve — each card
/// translating along its fan angle, rotating to match and lifting its drop
/// shadow — and stacking them back on a second tap.
///
/// Collapsed, the cards stack with a 2% scale step per level so the pile
/// reads as depth; spread, they fan across a 90-degree span of
/// [spreadRadius] with the edge cards dropping slightly lower. Under reduced
/// motion the deck jumps straight between states. The whole deck is
/// announced to screen readers as an expandable button "Card deck, N cards".
/// An empty list renders nothing, and non-finite or non-positive dimensions
/// collapse to zero.
class SbMorphingCardDeck extends StatefulWidget {
  /// The cards, stacked back to front in list order; must not be empty.
  final List<Widget> cards;

  /// Width of each card; defaults to 250.
  final double cardWidth;

  /// Height of each card; defaults to 350.
  final double cardHeight;

  /// Radius of the fanned-out arc; defaults to 100.
  final double spreadRadius;

  const SbMorphingCardDeck({
    super.key,
    required this.cards,
    this.cardWidth = 250.0,
    this.cardHeight = 350.0,
    this.spreadRadius = 100.0,
  });

  @override
  State<SbMorphingCardDeck> createState() => _SbMorphingCardDeckState();
}

class _SbMorphingCardDeckState extends State<SbMorphingCardDeck> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isSpread = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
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

  void _toggleDeck() {
    if (_reduceMotion) {
      // Reduced motion jumps straight between stacked and fanned.
      _controller.value = _isSpread ? 0.0 : 1.0;
    } else if (_isSpread) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
    setState(() {
      _isSpread = !_isSpread;
    });
  }

  @override
  Widget build(BuildContext context) {
    // If there are no cards, return empty
    if (widget.cards.isEmpty) return const SizedBox();

    // Non-finite dimensions produced a NaN-sized box and blank deck.
    final cardWidth = widget.cardWidth.isFinite && widget.cardWidth > 0
        ? widget.cardWidth
        : 0.0;
    final cardHeight = widget.cardHeight.isFinite && widget.cardHeight > 0
        ? widget.cardHeight
        : 0.0;
    final spreadRadius =
        widget.spreadRadius.isFinite && widget.spreadRadius > 0
        ? widget.spreadRadius
        : 0.0;

    return Semantics(
      button: true,
      expanded: _isSpread,
      label: 'Card deck, ${widget.cards.length} cards',
      excludeSemantics: true,
      onTap: _toggleDeck,
      child: GestureDetector(
      onTap: _toggleDeck,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        // The container needs to be wide/tall enough to hold the spread cards
        width: cardWidth + (spreadRadius * 2),
        height: cardHeight + (spreadRadius * 2),
        child: Stack(
          alignment: Alignment.center,
          children: List.generate(widget.cards.length, (index) {
            // We calculate exactly how far to spread this specific card
            // We want them evenly fanned out in a semi-circle or full circle
            // For a deck of cards, a fan shape (e.g. -45 deg to +45 deg) looks best
            final double fanAngleSpan = math.pi / 2; // 90 degrees total spread

            // Calculate the angle for this specific card
            // If length is 1, it just stays at 0. Otherwise, spread evenly.
            final double normalizedIndex = widget.cards.length > 1
                ? (index / (widget.cards.length - 1)) - 0.5
                : 0.0;

            final double targetAngle = normalizedIndex * fanAngleSpan;

            // We also want them to move out slightly along the Y and X axis to create the fan shape
            final double targetX = math.sin(targetAngle) * spreadRadius;

            // Cards on the edges should drop down slightly lower than center cards
            // Cosine of 0 is 1 (center card). Cosine of +/- 45 deg is ~0.7.
            // So we invert it: center card stays high, edge cards drop down.
            final double dropDistance = spreadRadius * 0.5;
            final double targetY = (1.0 - math.cos(targetAngle)) * dropDistance;

            return AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                // We use a spring curve for the spread animation
                final double curvedValue = Curves.easeOutBack.transform(_controller.value);

                // Interpolate position and rotation
                final double currentX = targetX * curvedValue;
                final double currentY = targetY * curvedValue;
                final double currentRotation = targetAngle * curvedValue;

                // Scale down background cards slightly when collapsed so they look like a stack
                final double reverseIndex = (widget.cards.length - 1 - index).toDouble();
                final double collapsedScale = 1.0 - (reverseIndex * 0.02);
                final double currentScale = collapsedScale + ((1.0 - collapsedScale) * curvedValue);

                return Transform.translate(
                  offset: Offset(currentX, currentY),
                  child: Transform.rotate(
                    angle: currentRotation,
                    child: Transform.scale(
                      scale: currentScale,
                      child: Container(
                        width: cardWidth,
                        height: cardHeight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16.0),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 15,
                              // Shadow drops down and right, moves further away when spread
                              offset: Offset(2 * (index + 1).toDouble(), 5 + (5 * curvedValue)),
                            )
                          ]
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: widget.cards[index],
                      ),
                    ),
                  ),
                );
              },
            );
          }),
        ),
      ),
      ),
    );
  }
}
