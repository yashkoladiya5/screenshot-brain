import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A drag-to-spin 3D carousel: [items] are arranged on a cylinder of the
/// given [radius], and dragging horizontally rotates the ring. Items scale,
/// fade and dip as they move toward the back, and are z-sorted so front
/// items render on top.
///
/// On release the ring snaps to the nearest item with a 600 ms ease-out,
/// factoring in drag velocity; under reduced motion the snap is instant.
/// Exposed to screen readers as "Rotating carousel, N items. Swipe to
/// spin.". Requires at least one item.
class Sb3dPerspectiveCarousel extends StatefulWidget {
  /// The items around the ring; must not be empty.
  final List<Widget> items;

  /// Radius of the cylinder in logical pixels; defaults to 160.
  final double radius;

  /// Width of each item; defaults to 140.
  final double itemWidth;

  /// Height of each item; defaults to 200.
  final double itemHeight;

  const Sb3dPerspectiveCarousel({
    super.key,
    required this.items,
    this.radius = 160.0,
    this.itemWidth = 140.0,
    this.itemHeight = 200.0,
  }) : assert(items.length > 0);

  @override
  State<Sb3dPerspectiveCarousel> createState() =>
      _Sb3dPerspectiveCarouselState();
}

class _Sb3dPerspectiveCarouselState extends State<Sb3dPerspectiveCarousel>
    with SingleTickerProviderStateMixin {
  late AnimationController _springController;
  late Animation<double> _springAnimation;

  // The absolute rotation angle of the entire carousel (in radians)
  double _currentAngle = 0.0;
  bool _reduceMotion = false;
  @override
  void initState() {
    super.initState();
    _springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    // Armed up front: the listener below reads it on every tick and a
    // stray controller tick before the first pan end used to hit a
    // LateInitializationError.
    _springAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _springController, curve: Curves.easeOutCubic),
    );

    _springController.addListener(() {
      if (!mounted) return;
      setState(() {
        _currentAngle = _springAnimation.value;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  void _onPanStart(DragStartDetails details) {
    if (_springController.isAnimating) {
      _springController.stop();
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      // Convert horizontal pixel drag to radian rotation
      // Moving 1 full radius horizontally = 1 radian of rotation
      // A zero/negative radius divided to NaN and parked the carousel at a
      // NaN angle (NaN offsets assert inside Transform.translate).
      final radius = widget.radius.isFinite && widget.radius > 0
          ? widget.radius
          : 160.0;
      _currentAngle += details.delta.dx / radius;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    // When released, we want to snap to the nearest item perfectly
    if (widget.items.isEmpty) return;

    // The angle difference between each item
    final double anglePerItem = (math.pi * 2) / widget.items.length;

    // Add velocity momentum to the angle before snapping
    final double velocity = details.primaryVelocity ?? 0;
    double targetAngle = _currentAngle + (velocity / 1000.0);

    // Find the nearest perfectly aligned angle
    // We round to the nearest multiple of anglePerItem
    int nearestIndex = (targetAngle / anglePerItem).round();
    double finalAngle = nearestIndex * anglePerItem;

    if (_reduceMotion) {
      setState(() => _currentAngle = finalAngle);
      return;
    }

    _springAnimation = Tween<double>(begin: _currentAngle, end: finalAngle)
        .animate(
          CurvedAnimation(
            parent: _springController,
            curve: Curves.easeOutCubic, // Smooth snap
          ),
        );

    _springController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final int itemCount = widget.items.length;
    if (itemCount == 0) {
      return const SizedBox.shrink();
    }
    // Geometry sanitisation: the pan math and the layout box below both read
    // these; a negative/NaN value asserted inside SizedBox/Container or sent
    // NaN offsets through the whole transform chain.
    final radius = widget.radius.isFinite && widget.radius > 0
        ? widget.radius
        : 160.0;
    final itemWidth = widget.itemWidth.isFinite && widget.itemWidth > 0
        ? widget.itemWidth
        : 0.0;
    final itemHeight = widget.itemHeight.isFinite && widget.itemHeight > 0
        ? widget.itemHeight
        : 0.0;
    final double anglePerItem = (math.pi * 2) / itemCount;

    // We apply a Z-index approximation. Flutter Stack renders back-to-front,
    // so we first collect the computed geometry per item and sort by depth
    // to get perfect z-sorting: front items render on top of back items.
    final List<_CarouselItemData>
    sortedItems = List<_CarouselItemData>.generate(itemCount, (index) {
      // Calculate the mathematical position of this item on the 3D cylinder

      // 1. Calculate the item's individual angle relative to the current carousel rotation
      final double itemAngle = (index * anglePerItem) + _currentAngle;

      // Normalize angle between -pi and pi so we know if it's in front or behind
      double normalizedAngle = itemAngle % (math.pi * 2);
      if (normalizedAngle > math.pi) normalizedAngle -= math.pi * 2;
      if (normalizedAngle < -math.pi) normalizedAngle += math.pi * 2;

      // 2. 3D Math: Z-index depth calculation
      // -1.0 means it's at the very back, 1.0 means it's at the very front
      final double depth = math.cos(normalizedAngle);

      // 3. If it's completely in the back (depth < -0.5) we could hide it for performance,
      // but we'll render it with scaling to simulate true 3D

      // 4. Calculate X position on the screen based on sine (horizontal spread)
      final double xOffset = math.sin(normalizedAngle) * radius;

      // 5. Calculate scale (items in the back are smaller)
      // depth is [-1, 1]. We map it to [0.5, 1.0] for scale.
      final double scale = 0.75 + (depth * 0.25);

      // 6. Calculate opacity (fade out items in the far back)
      // If depth is less than 0 (in back half), start fading
      final double opacity = depth > -0.2
          ? 1.0
          : (1.0 + (depth + 0.2)).clamp(0.0, 1.0);

      // 7. Calculate Y offset for a slight "tilt" effect (closer items dip slightly)
      final double yOffset = (1.0 - depth) * 20.0;

      return _CarouselItemData(
        widget: widget.items[index],
        depth: depth,
        xOffset: xOffset,
        yOffset: yOffset,
        scale: scale,
        opacity: opacity,
        angle: normalizedAngle,
      );
    })..sort((a, b) => a.depth.compareTo(b.depth));

    return Semantics(
      container: true,
      label: 'Rotating carousel, ${widget.items.length} items. Swipe to spin.',
      child: GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      onPanCancel: () => _onPanEnd(DragEndDetails()),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: SizedBox(
          width: double.infinity,
          height: itemHeight * 1.5,
          child: Stack(
            alignment: Alignment.center,
            children: sortedItems.map((data) {
              return Transform.translate(
                offset: Offset(data.xOffset, data.yOffset),
                child: Transform.scale(
                  scale: data.scale,
                  child: Opacity(
                    opacity: data.opacity,
                    child: Container(
                      width: itemWidth,
                      height: itemHeight,
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: 0.2 * data.depth.clamp(0.0, 1.0),
                            ),
                            blurRadius: 20 * data.scale,
                            offset: Offset(0, 10 * data.scale),
                          ),
                        ],
                      ),
                      child: data.widget,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
      ),
    );
  }
}

// Helper class to store calculations so we can sort them before rendering
class _CarouselItemData {
  final Widget widget;
  final double depth;
  final double xOffset;
  final double yOffset;
  final double scale;
  final double opacity;
  final double angle;

  _CarouselItemData({
    required this.widget,
    required this.depth,
    required this.xOffset,
    required this.yOffset,
    required this.scale,
    required this.opacity,
    required this.angle,
  });
}
