import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One card of an [SbExpandingCards] row: a background [image] with a
/// [title], optional [subtitle] and optional [content] widget shown when
/// the card is expanded.
class SbExpandingCardItem {
  /// Card headline, shown horizontally when active and rotated vertically
  /// when collapsed.
  final String title;

  /// Optional supporting line under the title.
  final String? subtitle;

  /// Background image, covering the card and darkened when inactive.
  final ImageProvider image;

  /// Optional extra widget shown beneath the copy while expanded.
  final Widget? content;

  const SbExpandingCardItem({
    required this.title,
    required this.image,
    this.subtitle,
    this.content,
  });
}

/// A row of expanding image cards: tapping a card makes it the active one,
/// widening it (flex [expandedFlex] vs [collapsedFlex], scaled by ten and
/// clamped to 1-1000) over 500 ms with an ease-out-quint curve while its
/// gradient overlay, title, subtitle and content fade in over 400 ms.
///
/// Inactive cards are darkened and show their title rotated vertically;
/// their content is excluded from the semantics tree, with each card
/// announced as a selected/unselected button "title. subtitle". Under
/// reduced motion all transitions are instant. Non-negative geometry only:
/// negative [height] or [borderRadius] render as zero. Requires at least
/// one item.
class SbExpandingCards extends StatefulWidget {
  /// The cards, left to right; must not be empty.
  final List<SbExpandingCardItem> items;

  /// Height of the row; defaults to 400.
  final double height;

  /// Flex weight of the active card; defaults to 5.
  final double expandedFlex;

  /// Flex weight of each collapsed card; defaults to 1.
  final double collapsedFlex;

  /// Corner radius of the cards; defaults to [SBRadius.lg].
  final double borderRadius;

  const SbExpandingCards({
    super.key,
    required this.items,
    this.height = 400.0,
    this.expandedFlex = 5.0,
    this.collapsedFlex = 1.0,
    this.borderRadius = SBRadius.lg,
  }) : assert(items.length > 0);

  @override
  State<SbExpandingCards> createState() => _SbExpandingCardsState();
}

class _SbExpandingCardsState extends State<SbExpandingCards> {
  int _activeIndex = 0;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration layoutDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 500);
    final Duration fadeDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 400);
    final int activeIndex = widget.items.isEmpty
        ? 0
        : _activeIndex.clamp(0, widget.items.length - 1);

    final height = widget.height < 0 ? 0.0 : widget.height;
    final radius = widget.borderRadius < 0 ? 0.0 : widget.borderRadius;
    return SizedBox(
      height: height,
      child: Row(
        children: List.generate(widget.items.length, (index) {
          final bool isActive = activeIndex == index;
          final item = widget.items[index];

          return Expanded(
            // Scaled by ten and truncated: any flex below 0.1 (the natural way
            // to express a subtle collapse) became 0, and Expanded asserts that
            // flex is greater than zero, so the whole row threw.
            flex: ((isActive ? widget.expandedFlex : widget.collapsedFlex) * 10)
                .round()
                .clamp(1, 1000),
            child: Semantics(
              button: true,
              selected: isActive,
              label: item.subtitle == null || item.subtitle!.isEmpty
                  ? item.title
                  : '${item.title}. ${item.subtitle}',
              onTap: () {
                setState(() {
                  _activeIndex = index;
                });
              },
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _activeIndex = index;
                  });
                },
                child: AnimatedContainer(
                  duration: layoutDuration,
                  curve: Curves.easeOutQuint,
                  margin: EdgeInsets.only(
                    right: index == widget.items.length - 1 ? 0 : SBSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    image: DecorationImage(
                      image: item.image,
                      fit: BoxFit.cover,
                      // Slightly darken inactive cards
                      colorFilter: isActive
                          ? null
                          : ColorFilter.mode(
                              Colors.black.withValues(alpha: 0.3),
                              BlendMode.darken,
                            ),
                    ),
                    boxShadow: [
                      if (isActive)
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 10),
                        ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: Stack(
                      children: [
                        // Gradient overlay at bottom for text readability
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          height: height * 0.4,
                          child: AnimatedOpacity(
                            opacity: isActive ? 1.0 : 0.0,
                            duration: fadeDuration,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.8),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Content (Text & custom widget)
                        Positioned(
                          bottom: SBSpacing.lg,
                          left: SBSpacing.lg,
                          right: SBSpacing.lg,
                          child: AnimatedOpacity(
                            opacity: isActive ? 1.0 : 0.0,
                            duration: fadeDuration,
                            // Delay the text fade in slightly for a smoother sequence
                            curve: const Interval(
                              0.2,
                              1.0,
                              curve: Curves.easeOut,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (item.subtitle != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    item.subtitle!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: Colors.white.withValues(
                                            alpha: 0.8,
                                          ),
                                        ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                if (item.content != null) ...[
                                  const SizedBox(height: SBSpacing.md),
                                  item.content!,
                                ],
                              ],
                            ),
                          ),
                        ),

                        // Vertical text for collapsed state
                        if (!isActive)
                          Positioned.fill(
                            child: Center(
                              child: RotatedBox(
                                quarterTurns: 3, // Rotate 270 degrees
                                child: Text(
                                  item.title,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: Colors.white.withValues(
                                          alpha: 0.9,
                                        ),
                                        fontWeight: FontWeight.bold,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
