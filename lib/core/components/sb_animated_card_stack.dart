import 'package:flutter/material.dart';

/// A deck of [cards] stacked with depth: the current card sits on top while
/// the next cards peek out below it, scaled, offset by [spacing] and faded.
///
/// A horizontal drag with velocity advances or rewinds the deck (wrapping
/// around), animating position, scale and opacity over 400 ms — instantly
/// under reduced motion. Only the top card receives taps and screen-reader
/// focus; the cards behind it are decoration.
class SbAnimatedCardStack extends StatefulWidget {
  /// The cards in the deck; the first is shown on top.
  final List<Widget> cards;

  /// Width of each card; defaults to 300.
  final double cardWidth;

  /// Height of each card; defaults to 400.
  final double cardHeight;

  /// Vertical offset between stacked cards; defaults to 15.
  final double spacing;

  const SbAnimatedCardStack({
    super.key,
    required this.cards,
    this.cardWidth = 300.0,
    this.cardHeight = 400.0,
    this.spacing = 15.0,
  });

  @override
  State<SbAnimatedCardStack> createState() => _SbAnimatedCardStackState();
}

class _SbAnimatedCardStackState extends State<SbAnimatedCardStack> {
  int _currentIndex = 0;

  void _onPanEnd(DragEndDetails details) {
    // An empty deck made both modulo expressions divide by zero, and
    // `primaryVelocity` is nullable — the `!` threw before either branch ran.
    final velocity = details.primaryVelocity;
    if (velocity == null || widget.cards.isEmpty) return;
    setState(() {
      if (velocity < 0) {
        _currentIndex = (_currentIndex + 1) % widget.cards.length;
      } else if (velocity > 0) {
        _currentIndex =
            (_currentIndex - 1 + widget.cards.length) % widget.cards.length;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardWidth = widget.cardWidth.isFinite && widget.cardWidth > 0
        ? widget.cardWidth
        : 0.0;
    final cardHeight = widget.cardHeight.isFinite && widget.cardHeight > 0
        ? widget.cardHeight
        : 0.0;
    final spacing = widget.spacing.isFinite && widget.spacing > 0
        ? widget.spacing
        : 0.0;
    final duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : const Duration(milliseconds: 400);
    return GestureDetector(
      onHorizontalDragEnd: _onPanEnd,
      child: SizedBox(
        width: cardWidth,
        height: cardHeight + (spacing * 3),
        child: Stack(
          alignment: Alignment.topCenter,
          children: List.generate(widget.cards.length, (index) {
            int relativeIndex =
                (index - _currentIndex + widget.cards.length) %
                widget.cards.length;

            if (relativeIndex > 3) return const SizedBox.shrink();

            final double scale = 1.0 - (relativeIndex * 0.05);
            final double topOffset = relativeIndex * spacing;
            final double opacity = 1.0 - (relativeIndex * 0.2);

            // Only the top card is interactive/readable; the ones behind are
            // decoration and should not be focusable.
            final content = Container(
              width: cardWidth,
              height: cardHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: widget.cards[index],
            );
            return AnimatedPositioned(
              duration: duration,
              curve: Curves.easeOutCubic,
              top: topOffset,
              child: AnimatedScale(
                scale: scale,
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedOpacity(
                  opacity: opacity.clamp(0.0, 1.0),
                  duration: duration,
                  child: IgnorePointer(
                    ignoring: relativeIndex != 0,
                    child: ExcludeSemantics(
                      excluding: relativeIndex != 0,
                      child: content,
                    ),
                  ),
                ),
              ),
            );
          }).reversed.toList(),
        ),
      ),
    );
  }
}
