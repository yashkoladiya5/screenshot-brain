import 'package:flutter/material.dart';

/// A scroll-linked parallax image: [imageUrl] fills a [height]-tall box and
/// drifts vertically against the enclosing scrollable's position, scaled by
/// [parallaxFactor] (asserted 0-1; non-finite falls back to 0) — the image
/// is rendered taller than the box so it can slide without exposing edges.
///
/// The offset tracks the list item's position within the viewport (0 at the
/// top edge through 0.5 at the centre to 1 at the bottom). Failed loads show
/// a broken-image placeholder on the surface container, and a negative
/// [height] renders as zero. Screen readers hear an image labelled
/// "Parallax image".
class SbParallaxImage extends StatelessWidget {
  /// URL of the image to load and parallax.
  final String imageUrl;

  /// Height of the visible box; defaults to 250.
  final double height;

  /// Strength of the parallax drift from 0 (pinned) to 1; defaults to 0.2.
  final double parallaxFactor;

  const SbParallaxImage({
    super.key,
    required this.imageUrl,
    this.height = 250.0,
    this.parallaxFactor = 0.2,
  }) : assert(parallaxFactor >= 0.0 && parallaxFactor <= 1.0);

  @override
  Widget build(BuildContext context) {
    final safeHeight = height < 0 ? 0.0 : height;
    final factor = parallaxFactor.isFinite
        ? parallaxFactor.clamp(0.0, 1.0)
        : 0.0;
    return Semantics(
      image: true,
      label: 'Parallax image',
      excludeSemantics: true,
      child: SizedBox(
        height: safeHeight,
        child: ClipRect(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Flow(
                delegate: _ParallaxFlowDelegate(
                  scrollable: Scrollable.of(context),
                  listItemContext: context,
                  parallaxFactor: factor,
                ),
                children: [
                  Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    width: constraints.maxWidth,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      child: const Center(
                        child: Icon(Icons.broken_image_rounded, size: 48),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ParallaxFlowDelegate extends FlowDelegate {
  final ScrollableState scrollable;
  final BuildContext listItemContext;
  final double parallaxFactor;

  _ParallaxFlowDelegate({
    required this.scrollable,
    required this.listItemContext,
    required this.parallaxFactor,
  }) : super(repaint: scrollable.position);

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    return BoxConstraints.tightFor(
      width: constraints.maxWidth,
      // Make the image slightly taller than the container to allow for parallax scrolling
      height:
          constraints.maxHeight + (constraints.maxHeight * parallaxFactor * 2),
    );
  }

  @override
  void paintChildren(FlowPaintingContext context) {
    // Calculate the position of the list item within the viewport
    final scrollableBox = scrollable.context.findRenderObject() as RenderBox;
    final listItemBox = listItemContext.findRenderObject() as RenderBox;
    final listItemOffset = listItemBox.localToGlobal(
      listItemBox.size.centerLeft(Offset.zero),
      ancestor: scrollableBox,
    );

    // Determine the percent position of the list item within the scrollable area
    final viewportDimension = scrollable.position.viewportDimension;
    final scrollFraction = (listItemOffset.dy / viewportDimension).clamp(
      0.0,
      1.0,
    );

    // Calculate the vertical alignment based on the scroll fraction
    // scrollFraction 0.0 -> Alignment.top (parallaxFactor)
    // scrollFraction 0.5 -> Alignment.center (0.0)
    // scrollFraction 1.0 -> Alignment.bottom (-parallaxFactor)
    final verticalAlignment = (0.5 - scrollFraction) * parallaxFactor * 2;

    // Convert the alignment into a pixel offset
    final childHeight = context.getChildSize(0)!.height;
    final containerHeight = context.size.height;
    final yOffset =
        ((containerHeight - childHeight) / 2) +
        (childHeight * verticalAlignment / 2);

    context.paintChild(
      0,
      transform: Matrix4.translationValues(0.0, yOffset, 0.0),
    );
  }

  @override
  bool shouldRepaint(covariant _ParallaxFlowDelegate oldDelegate) {
    return scrollable != oldDelegate.scrollable ||
        listItemContext != oldDelegate.listItemContext ||
        parallaxFactor != oldDelegate.parallaxFactor;
  }
}
