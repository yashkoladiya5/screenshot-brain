import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A 3D page carousel: [items] are laid out on a [PageView] with a 0.6
/// viewport fraction, and each item scales, rotates toward the center and
/// fades with its distance from the current page.
///
/// The current item is announced to screen readers as "Carousel. Item N of
/// M". Under reduced motion items stay flat and opaque (non-current items
/// drop to 35% opacity) so the active page is still obvious. If [items]
/// shrinks below the current page, the carousel jumps back into range.
class Sb3DCarousel extends StatefulWidget {
  /// The pages to carousel through; must not be empty.
  final List<Widget> items;

  /// Height of the carousel; defaults to 300.
  final double height;

  /// Width given to each item; defaults to 200.
  final double itemWidth;

  /// Perspective strength for the 3D transform; defaults to 0.002.
  final double perspective;

  const Sb3DCarousel({
    super.key,
    required this.items,
    this.height = 300.0,
    this.itemWidth = 200.0,
    this.perspective = 0.002,
  }) : assert(items.length > 0);

  @override
  State<Sb3DCarousel> createState() => _Sb3DCarouselState();
}

class _Sb3DCarouselState extends State<Sb3DCarousel> {
  PageController? _pageController;
  double _currentPage = 0.0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    // Use a viewport fraction to show adjacent items
    _pageController = PageController(viewportFraction: 0.6);
    _pageController!.addListener(() {
      if (!mounted) return;
      setState(() {
        _currentPage = _pageController!.page ?? 0.0;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant Sb3DCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.length != oldWidget.items.length) {
      _currentPage = _currentPage.clamp(
        0.0,
        widget.items.isEmpty ? 0.0 : (widget.items.length - 1).toDouble(),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController?.hasClients == true) {
          _pageController!.jumpToPage(_currentPage.round());
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final itemWidth = widget.itemWidth.isFinite && widget.itemWidth > 0
        ? widget.itemWidth
        : 0.0;
    final perspective = widget.perspective.isFinite
        ? widget.perspective
        : 0.002;
    return Semantics(
      container: true,
      label:
          'Carousel. Item ${(_currentPage.round() + 1).clamp(1, widget.items.length)} '
          'of ${widget.items.length}',
      child: SizedBox(
        height: height,
        child: PageView.builder(
          controller: _pageController,
          itemCount: widget.items.length,
          itemBuilder: (context, index) {
            // Calculate distance from center (0 = center, -1 = left, 1 = right)
            final double diff = (index - _currentPage);
            final double absDiff = diff.abs();

            // Interpolate values for the 3D effect
            // Scale down items that are further away
            final double scale = (1 - (absDiff * 0.3)).clamp(0.5, 1.0);
            // Rotate items on the Y axis
            final double rotateY = -diff * math.pi / 4;
            // Shift items slightly back in Z space
            final double translateZ = -absDiff * 100;
            // Fade out items that are further away
            final double opacity = (1 - (absDiff * 0.5)).clamp(0.0, 1.0);

            final matrix = Matrix4.identity()
              ..setEntry(3, 2, perspective) // Apply perspective
              ..translateByDouble(0.0, 0.0, translateZ, 1.0) // Push back
              // Reduced motion keeps the current item flat and opaque
              // instead of rendering it mid-rotation.
              ..rotateY(_reduceMotion ? 0.0 : rotateY) // Rotate towards center
              ..scaleByDouble(
                _reduceMotion ? 1.0 : scale,
                _reduceMotion ? 1.0 : scale,
                _reduceMotion ? 1.0 : scale,
                1.0,
              ); // Scale down

            return Transform(
              transform: matrix,
              alignment: Alignment.center,
              child: Opacity(
                // Off-page items still fade so the flat reduced-motion view
                // communicates which page is active.
                opacity: _reduceMotion
                    ? (index == _currentPage.round() ? 1.0 : 0.35)
                    : opacity,
                child: Center(
                  child: SizedBox(
                    width: itemWidth,
                    // Let height be determined by parent constraints or child
                    child: widget.items[index],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
