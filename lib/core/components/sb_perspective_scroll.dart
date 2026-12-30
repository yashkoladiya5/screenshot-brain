import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A perspective card stack: a [ListView] of fixed-[itemHeight] rows where
/// each row rotates around the X axis (up to 60 degrees) based on its
/// distance from the screen's vertical centre, scaling down to 80% and
/// fading to 50% at the edges, so the list reads like a curved carousel
/// wheel while scrolling.
///
/// Rows near the centre are flat, full-size and opaque; the rotation uses a
/// light perspective projection and the distance is clamped so off-screen
/// rows never spin wildly. A negative [itemHeight] renders as zero. Each row
/// is padded horizontally by 16 px and vertically by 8 px.
class SbPerspectiveScroll extends StatefulWidget {
  /// The rows, one per list item.
  final List<Widget> children;

  /// Height of each row; defaults to 200.
  final double itemHeight;

  const SbPerspectiveScroll({
    super.key,
    required this.children,
    this.itemHeight = 200.0,
  });

  @override
  State<SbPerspectiveScroll> createState() => _SbPerspectiveScrollState();
}

class _SbPerspectiveScrollState extends State<SbPerspectiveScroll> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemHeight = widget.itemHeight < 0 ? 0.0 : widget.itemHeight;
    return ListView.builder(
      controller: _scrollController,
      itemCount: widget.children.length,
      itemBuilder: (context, index) {
        // Find the Y position of this item relative to the viewport
        // A standard list item starts at index * itemHeight.
        // The scroll offset tells us how far down we've scrolled.
        double itemPosition =
            (index * itemHeight) -
            (_scrollController.hasClients ? _scrollController.offset : 0);

        // Find the center of the screen
        final double screenHeight = MediaQuery.sizeOf(context).height;
        final double screenCenter = screenHeight / 2;

        // Find center of this item
        final double itemCenter = itemPosition + (itemHeight / 2);

        // Calculate distance from center (-1.0 to 1.0)
        double distanceFromCenter = (itemCenter - screenCenter) / screenCenter;

        // Clamp distance so it doesn't spin infinitely off screen
        distanceFromCenter = distanceFromCenter.clamp(-1.0, 1.0);

        // Calculate 3D rotation based on distance from center
        // At center (0.0), rotation is 0.
        // At edges (-1.0 or 1.0), rotation is max (e.g. 60 degrees)
        final double maxRotation = math.pi / 3; // 60 degrees
        final double rotation = distanceFromCenter * maxRotation;

        // Calculate scale and opacity to enhance the 3D effect
        final double scale = 1.0 - (distanceFromCenter.abs() * 0.2);
        final double opacity = 1.0 - (distanceFromCenter.abs() * 0.5);

        return Transform(
          alignment: FractionalOffset.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // Perspective
            ..rotateX(rotation) // Rotate vertically
            ..scaleByDouble(scale, scale, scale, 1.0),
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: SizedBox(
              height: itemHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: widget.children[index],
              ),
            ),
          ),
        );
      },
    );
  }
}
