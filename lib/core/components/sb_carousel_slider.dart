import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A paged carousel of [items]: each page is a rounded, padded tile, and
/// with [showIndicators] (and more than one item) a bottom pill shows one
/// dot per item, the active one stretched to 16 px.
///
/// With [autoPlay] the carousel advances every [autoPlayInterval] (floored
/// at 1 second) with a 600 ms animated turn, or an instant jump under
/// reduced motion; enabling autoplay later, or swapping the item list, also
/// (re)starts the loop. If [items] shrinks past the current page the
/// carousel jumps back to the first. The indicator is announced as "Page N
/// of M"; an empty list renders an empty box of [height].
class SbCarouselSlider extends StatefulWidget {
  /// The pages to carousel through.
  final List<Widget> items;

  /// Height of the carousel; defaults to 200.
  final double height;

  /// Whether the carousel advances on a timer; defaults to false.
  final bool autoPlay;

  /// Delay between auto-play advances; values under 1 second are raised to
  /// 1 second. Defaults to 4 seconds.
  final Duration autoPlayInterval;

  /// Whether to draw the page-indicator pill; defaults to true.
  final bool showIndicators;

  const SbCarouselSlider({
    super.key,
    required this.items,
    this.height = 200.0,
    this.autoPlay = false,
    this.autoPlayInterval = const Duration(seconds: 4),
    this.showIndicators = true,
  });

  @override
  State<SbCarouselSlider> createState() => _SbCarouselSliderState();
}

class _SbCarouselSliderState extends State<SbCarouselSlider> {
  late PageController _pageController;
  int _currentPage = 0;
  bool _isAutoPlaying = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    if (widget.autoPlay && widget.items.isNotEmpty) {
      _startAutoPlay();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant SbCarouselSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Turning autoplay on after the first frame (or swapping the item list)
    // used to leave the carousel static, because the loop only started in
    // initState.
    if (widget.items.isEmpty) {
      _isAutoPlaying = false;
    } else if (widget.autoPlay && !_isAutoPlaying) {
      _startAutoPlay();
    } else if (!widget.autoPlay) {
      _isAutoPlaying = false;
    }
    if (_currentPage >= widget.items.length) {
      _currentPage = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      });
    }
  }

  @override
  void dispose() {
    _isAutoPlaying = false;
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoPlay() {
    if (_isAutoPlaying || widget.items.length <= 1) return;
    _isAutoPlaying = true;
    _autoPlayLoop();
  }

  Future<void> _autoPlayLoop() async {
    while (_isAutoPlaying && mounted) {
      // A zero/negative delay made this loop spin without yielding frames.
      final interval = widget.autoPlayInterval < const Duration(seconds: 1)
          ? const Duration(seconds: 1)
          : widget.autoPlayInterval;
      await Future.delayed(interval);
      if (!mounted) break;

      int nextPage = _currentPage + 1;
      if (nextPage >= widget.items.length) {
        nextPage = 0;
      }

      if (_pageController.hasClients) {
        if (_reduceMotion) {
          _pageController.jumpToPage(nextPage);
        } else {
          _pageController.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOutCubic,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.items.isEmpty) return SizedBox(height: height);

    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.items.length,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: SBSpacing.sm),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(SBRadius.lg),
                  child: widget.items[index],
                ),
              );
            },
          ),
          if (widget.showIndicators && widget.items.length > 1)
            Positioned(
              bottom: SBSpacing.sm,
              child: Semantics(
                label: 'Page ${_currentPage + 1} of ${widget.items.length}',
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SBSpacing.sm,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(SBRadius.full),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(widget.items.length, (index) {
                      final isActive = _currentPage == index;
                      return AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 2.0),
                        height: 6.0,
                        width: isActive ? 16.0 : 6.0,
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(3.0),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
