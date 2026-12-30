import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One card of an [SbParallaxCards] page: a [title] and [subtitle] over a
/// network [imageUrl], with a transparent-to-[overlayColor] gradient at the
/// bottom for legibility.
class SbParallaxCardData {
  /// Bold white headline at the bottom of the card.
  final String title;

  /// Lighter supporting line under the title.
  final String subtitle;

  /// URL of the background image; failures show a placeholder.
  final String imageUrl;

  /// Bottom gradient color behind the text; defaults to black54.
  final Color overlayColor;

  const SbParallaxCardData({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    this.overlayColor = Colors.black54,
  });
}

/// A parallax card carousel: a [PageView] of [cards] where each page's
/// image shifts horizontally against the swipe (alignment follows the page
/// offset, halved) inside a rounded, shadowed card with a gradient overlay
/// and bottom-aligned copy.
///
/// [viewportFraction] controls how much of the viewport each page fills
/// (clamped 0.1-1.0, default 0.85); [height] sets the carousel height (never
/// negative). Under reduced motion the image stays pinned while the page
/// swipe itself still works. An empty list renders nothing; changing the
/// card count jumps back to the first page.
class SbParallaxCards extends StatefulWidget {
  /// The cards, one per page; must not be empty to render.
  final List<SbParallaxCardData> cards;

  /// Height of the carousel; defaults to 350.
  final double height;

  /// Fraction of the viewport each page fills; defaults to 0.85.
  final double viewportFraction;

  const SbParallaxCards({
    super.key,
    required this.cards,
    this.height = 350.0,
    this.viewportFraction = 0.85,
  });

  @override
  State<SbParallaxCards> createState() => _SbParallaxCardsState();
}

class _SbParallaxCardsState extends State<SbParallaxCards> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      viewportFraction: widget.viewportFraction.isFinite
          ? widget.viewportFraction.clamp(0.1, 1.0)
          : 0.85,
    );
  }

  @override
  void didUpdateWidget(covariant SbParallaxCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cards.length != oldWidget.cards.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(0);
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
    final height = widget.height < 0 ? 0.0 : widget.height;
    if (widget.cards.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: height,
      child: PageView.builder(
        controller: _pageController,
        itemCount: widget.cards.length,
        itemBuilder: (context, index) {
          final card = widget.cards[index];

          return AnimatedBuilder(
            animation: _pageController,
            builder: (context, child) {
              double pageOffset = 0.0;
              if (_pageController.position.haveDimensions) {
                pageOffset = (_pageController.page ?? index.toDouble()) - index;
              }

              // Parallax calculation. Motion-reduced users keep the image
              // pinned; the page swipe itself is user-driven and stays.
              final bool reduceMotion =
                  MediaQuery.maybeDisableAnimationsOf(context) ?? false;
              final double alignmentOffset = reduceMotion
                  ? 0.0
                  : pageOffset *
                        0.5; // Controls the strength of the parallax effect

              return Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: SBSpacing.sm,
                  vertical: SBSpacing.md,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(SBRadius.xl),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(SBRadius.xl),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Image with parallax shift
                      Image.network(
                        card.imageUrl,
                        fit: BoxFit.cover,
                        alignment: Alignment(alignmentOffset, 0),
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey.shade800,
                          child: const Center(
                            child: Icon(
                              Icons.image_not_supported,
                              color: Colors.white,
                              size: 50,
                            ),
                          ),
                        ),
                      ),
                      // Gradient overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.transparent, card.overlayColor],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      // Text content
                      Padding(
                        padding: const EdgeInsets.all(SBSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              card.title,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    shadows: [
                                      const Shadow(
                                        color: Colors.black45,
                                        blurRadius: 4,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                            ),
                            const SizedBox(height: SBSpacing.xs),
                            Text(
                              card.subtitle,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    shadows: [
                                      const Shadow(
                                        color: Colors.black45,
                                        blurRadius: 4,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
