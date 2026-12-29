import 'dart:async';

import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A paging carousel: a [PageView] of [items] with optional dot indicators
/// (the current page's dot is elongated) and optional auto-play that loops
/// through the pages.
///
/// Auto-play is disabled for a single item and its interval is bumped to at
/// least 1 s (a zero/negative interval would fire continuously); under
/// reduced motion pages jump instead of animating. Shrinking the item list
/// clamps the current page and re-evaluates the timer. A non-finite or
/// non-positive [height] collapses the carousel to zero height.
class SbCarousel extends StatefulWidget {
  /// The pages to display; must not be empty.
  final List<Widget> items;

  /// The carousel's height; defaults to `200`.
  final double height;

  /// Whether to advance pages automatically; defaults to false.
  final bool autoPlay;

  /// The delay between auto-play advances; defaults to 4 s.
  final Duration autoPlayInterval;

  /// Whether to show the dot indicators; defaults to true (and only when
  /// there is more than one item).
  final bool showIndicators;

  const SbCarousel({
    super.key,
    required this.items,
    this.height = 200.0,
    this.autoPlay = false,
    this.autoPlayInterval = const Duration(seconds: 4),
    this.showIndicators = true,
  }) : assert(items.length > 0);

  @override
  State<SbCarousel> createState() => _SbCarouselState();
}

class _SbCarouselState extends State<SbCarousel> {
  late PageController _pageController;
  int _currentPage = 0;
  Timer? _autoPlayTimer;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoPlay();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant SbCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty) {
      _autoPlayTimer?.cancel();
      _autoPlayTimer = null;
      _currentPage = 0;
      return;
    }
    if (widget.items.length != oldWidget.items.length) {
      _currentPage = _currentPage.clamp(0, widget.items.length - 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_currentPage);
        }
      });
      // Re-evaluate the timer after a list change too: shrinking to a single
      // item used to leave the old periodic timer running forever.
      _startAutoPlay();
    }
    if (widget.autoPlay != oldWidget.autoPlay ||
        widget.autoPlayInterval != oldWidget.autoPlayInterval) {
      _startAutoPlay();
    }
  }

  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = null;
    if (!widget.autoPlay || widget.items.length <= 1) return;
    // A zero/negative interval fires continuously and pins the isolate.
    final interval = widget.autoPlayInterval < const Duration(seconds: 1)
        ? const Duration(seconds: 1)
        : widget.autoPlayInterval;
    _autoPlayTimer = Timer.periodic(interval, (_) {
      if (!mounted || widget.items.length <= 1) return;
      final nextPage = (_currentPage + 1) % widget.items.length;
      if (!_pageController.hasClients) return;
      if (_reduceMotion) {
        _pageController.jumpToPage(nextPage);
      } else {
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height,
          child: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            children: widget.items,
          ),
        ),
        if (widget.showIndicators && widget.items.length > 1) ...[
          const SizedBox(height: SBSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.items.length,
              (index) => Container(
                width: _currentPage == index ? 24.0 : 8.0,
                height: 8.0,
                margin: const EdgeInsets.symmetric(horizontal: 4.0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4.0),
                  color: _currentPage == index
                      ? colorScheme.primary
                      : colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
