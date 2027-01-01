import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A stacked-cards carousel: an invisible [PageView] drives a deck of
/// [cards] where the current card sits on top and each card behind it is
/// pushed down by [visibleOffset], scaled down by [depthFactor] per level
/// and faded by 30% per level, while cards scrolled past slide left by a
/// card width and fade out.
///
/// Swiping uses bouncing physics and translucent hit-testing so taps on the
/// visible cards still work. The box is [cardHeight] plus count times
/// [visibleOffset] tall; an empty list renders nothing. Card counts are
/// clamped when the list shrinks (the page jumps back into range), and
/// geometry is sanitised — non-positive sizes offset collapse, and
/// [depthFactor] clamps to 0-1. Announced to screen readers as "Card N of M".
class SbStackedCardsCarousel extends StatefulWidget {
  /// The cards, with index 0 on top when at rest; must not be empty to
  /// render.
  final List<Widget> cards;

  /// Width of each card; defaults to 300 and clamps non-positive values to
  /// zero.
  final double cardWidth;

  /// Height of each card; defaults to 400 and clamps non-positive values to
  /// zero.
  final double cardHeight;

  /// Vertical step per card behind the top one; defaults to 30.
  final double visibleOffset;

  /// Scale reduction per card behind the top one; defaults to 0.1 and
  /// clamps to 0-1.
  final double depthFactor;

  const SbStackedCardsCarousel({
    super.key,
    required this.cards,
    this.cardWidth = 300.0,
    this.cardHeight = 400.0,
    this.visibleOffset = 30.0,
    this.depthFactor = 0.1, // Scale reduction per card backwards
  });

  @override
  State<SbStackedCardsCarousel> createState() => _SbStackedCardsCarouselState();
}

class _SbStackedCardsCarouselState extends State<SbStackedCardsCarousel> {
  late PageController _pageController;
  double _currentPage = 0.0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);
    _pageController.addListener(() {
      if (!mounted) return;
      final page = (_pageController.page ?? 0.0).clamp(
        0.0,
        widget.cards.isEmpty ? 0.0 : (widget.cards.length - 1).toDouble(),
      );
      setState(() {
        _currentPage = page;
      });
    });
  }

  @override
  void didUpdateWidget(covariant SbStackedCardsCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cards.length != oldWidget.cards.length) {
      _currentPage = _currentPage.clamp(
        0.0,
        widget.cards.isEmpty ? 0.0 : (widget.cards.length - 1).toDouble(),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_currentPage.round());
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.isEmpty) return const SizedBox();
    final cardWidth = widget.cardWidth.isFinite && widget.cardWidth > 0
        ? widget.cardWidth
        : 0.0;
    final cardHeight = widget.cardHeight.isFinite && widget.cardHeight > 0
        ? widget.cardHeight
        : 0.0;
    final visibleOffset =
        widget.visibleOffset.isFinite && widget.visibleOffset > 0
        ? widget.visibleOffset
        : 0.0;
    final depthFactor = widget.depthFactor.isFinite
        ? widget.depthFactor.clamp(0.0, 1.0)
        : 0.0;
    final theme = Theme.of(context);

    return Semantics(
      container: true,
      label:
          'Card ${(_currentPage.round() + 1).clamp(1, widget.cards.length)} '
          'of ${widget.cards.length}',
      child: SizedBox(
        height: cardHeight + (widget.cards.length * visibleOffset),
        width: double.infinity,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            // Render cards from back to front
            ...List.generate(widget.cards.length, (index) {
              // Calculate how far this card is from the current focal page
              final double relativePosition = index - _currentPage;

              // If it's a previous card (scrolled past), we hide it or slide it out.
              // Let's slide it aggressively out to the left and fade it.
              if (relativePosition < -0.5) {
                final double slideOut = (relativePosition + 0.5) * cardWidth;
                return Positioned(
                  top: 0,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: Transform.translate(
                        offset: Offset(slideOut, 0),
                        child: Opacity(
                          opacity: (1.0 + (relativePosition + 0.5) * 2).clamp(
                            0.0,
                            1.0,
                          ),
                          child: SizedBox(
                            width: cardWidth,
                            height: cardHeight,
                            child: widget.cards[index],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }

              // For cards at or behind the current page:
              // Calculate depth and vertical offset
              final double clampedRelativePosition = math.max(
                0.0,
                relativePosition,
              );

              // Scale decreases as cards go further back
              final double scale = math.max(
                0.0,
                1.0 - (clampedRelativePosition * depthFactor),
              );

              // Vertical offset pushes cards down so they peek out
              final double verticalOffset =
                  clampedRelativePosition * visibleOffset;

              // Opacity decreases slightly for background cards
              final double opacity = math.max(
                0.0,
                1.0 - (clampedRelativePosition * 0.3),
              );

              return Positioned(
                top: verticalOffset,
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.topCenter,
                  child: Opacity(
                    opacity: opacity,
                    child: Container(
                      width: cardWidth,
                      height: cardHeight,
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.shadow.withValues(
                              alpha: 0.2,
                            ),
                            blurRadius: 15.0,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: widget.cards[index],
                    ),
                  ),
                ),
              );
            }).reversed, // Reverse to ensure index 0 is on top when currentPage is 0
            // An invisible PageView to handle the scrolling gestures
            Positioned.fill(
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.cards.length,
                physics: const BouncingScrollPhysics(),
                // Let taps reach the visible cards while swipes still scroll.
                hitTestBehavior: HitTestBehavior.translucent,
                itemBuilder: (context, index) {
                  return Container(color: Colors.transparent);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
