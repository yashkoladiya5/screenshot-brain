import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A cube-style [PageView] carousel: each page rotates up to 90 degrees
/// around a vertical edge as it moves away from center, darkening as it
/// turns away to fake cube faces.
///
/// With [autoPlay] enabled the carousel advances every [autoPlayInterval]
/// (floored at 1 second) with an 800 ms animated page turn, or an instant
/// jump under reduced motion. The active face is announced to screen
/// readers as "Cube carousel. Item N of M". If [children] changes length the
/// carousel resets to the first page.
class Sb3DCubeCarousel extends StatefulWidget {
  /// The pages to carousel through; ignored while empty.
  final List<Widget> children;

  /// Height of the carousel; defaults to 300.
  final double height;

  /// Whether the carousel advances on a timer; defaults to false.
  final bool autoPlay;

  /// Delay between auto-play advances; values under 1 second are raised to
  /// 1 second. Defaults to 3 seconds.
  final Duration autoPlayInterval;

  const Sb3DCubeCarousel({
    super.key,
    required this.children,
    this.height = 300.0,
    this.autoPlay = false,
    this.autoPlayInterval = const Duration(seconds: 3),
  });

  @override
  State<Sb3DCubeCarousel> createState() => _Sb3DCubeCarouselState();
}

class _Sb3DCubeCarouselState extends State<Sb3DCubeCarousel> {
  late PageController _pageController;
  double _currentPageValue = 0.0;
  bool _isAutoPlaying = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);
    _pageController.addListener(() {
      setState(() {
        _currentPageValue = _pageController.page ?? 0.0;
      });
    });

    if (widget.autoPlay && widget.children.isNotEmpty) {
      _startAutoPlay();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant Sb3DCubeCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.children.length != oldWidget.children.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      });
      // jumpToPage notifies the controller listener, but the Semantics label
      // below reads _currentPageValue directly: reset it now so a screen
      // reader hears the first item instead of the stale pre-shrink page.
      setState(() {
        _currentPageValue = 0.0;
      });
    }
    if (widget.autoPlay != oldWidget.autoPlay ||
        widget.autoPlayInterval != oldWidget.autoPlayInterval ||
        widget.children.length != oldWidget.children.length) {
      _isAutoPlaying = false;
      if (widget.autoPlay && widget.children.isNotEmpty) {
        _startAutoPlay();
      }
    }
  }

  void _startAutoPlay() {
    if (widget.children.length <= 1) return;
    _isAutoPlaying = true;
    _autoPlayLoop();
  }

  Future<void> _autoPlayLoop() async {
    while (_isAutoPlaying) {
      final interval = widget.autoPlayInterval < const Duration(seconds: 1)
          ? const Duration(seconds: 1)
          : widget.autoPlayInterval;
      await Future.delayed(interval);
      if (!mounted || !_isAutoPlaying) break;
      if (widget.children.isEmpty) break;

      // `page` is the fractional scroll position, so mid-flight it can be 1.7.
      // Truncating (page + 1) turned that into 2 and the deck skipped a card
      // every time the timer landed between pages.
      final int settledPage = (_pageController.page ?? 0).round();
      final int nextPage = (settledPage + 1) % widget.children.length;
      if (_reduceMotion) {
        _pageController.jumpToPage(nextPage);
      } else {
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      }
    }
  }

  @override
  void dispose() {
    _isAutoPlaying = false;
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.children.isEmpty) return const SizedBox();
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;

    return Semantics(
      container: true,
      label:
          'Cube carousel. Item ${(_currentPageValue.round() + 1).clamp(1, widget.children.length)} '
          'of ${widget.children.length}',
      child: SizedBox(
        height: height,
        child: PageView.builder(
          controller: _pageController,
          itemCount: widget.children.length,
          itemBuilder: (context, index) {
            // Calculate how far this page is from the exact center
            // 0 = exactly centered, -1 = exactly one page to the left, 1 = exactly one page to the right
            final double distance = (_currentPageValue - index);

            // If a page is more than 1 screen away, it's fully hidden and we don't need to do complex math
            if (distance.abs() > 1) {
              return const SizedBox();
            }

            // The rotation angle ranges from -90 degrees (-pi/2) to 90 degrees (pi/2)
            final double rotationAngle = distance * (math.pi / 2);

            // Determine the pivot point based on which direction it's rotating
            final FractionalOffset alignment = distance > 0
                ? FractionalOffset.centerRight
                : FractionalOffset.centerLeft;

            // As the face rotates away, we darken it to simulate lighting/shadows
            final double fadeValue = 1.0 - distance.abs();

            return Transform(
              alignment: alignment,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.002) // Perspective distortion
                ..rotateY(
                  rotationAngle,
                ), // Rotate on the Y axis to make it a cube face
              child: Stack(
                children: [
                  // The actual widget content
                  widget.children[index],

                  // The dynamic lighting shadow overlay
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(
                        alpha: (1 - fadeValue) * 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
