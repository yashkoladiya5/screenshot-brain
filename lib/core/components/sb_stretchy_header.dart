import 'package:flutter/material.dart';

/// A collapsible stretchy header: [header] sits behind a bouncing [ListView]
/// of [body] content padded down by [expandedHeight], shrinking from
/// [expandedHeight] to [collapsedHeight] as the list scrolls and sliding up
/// with it.
///
/// Overscrolling the top stretches the header taller and scales it around
/// its centre so it zooms — bounded so a zero-height header never divides by
/// zero — and only real scroll changes trigger rebuilds. Non-finite values
/// fall back to zero, and [collapsedHeight] clamps into 0..[expandedHeight]
/// so reversed bounds cannot throw. There is no reduced-motion suppression
/// because the header purely follows the user's own scrolling.
class SbStretchyHeader extends StatefulWidget {
  /// The header widget shown behind the scrolling body.
  final Widget header;

  /// The scrollable content shown below the expanded header.
  final Widget body;

  /// Height of the header when fully expanded; defaults to 250.
  final double expandedHeight;

  /// Smallest height the header collapses to; defaults to the toolbar height
  /// plus 40 and clamps into 0..[expandedHeight].
  final double collapsedHeight;

  const SbStretchyHeader({
    super.key,
    required this.header,
    required this.body,
    this.expandedHeight = 250.0,
    this.collapsedHeight =
        kToolbarHeight + 40.0, // Default appbar + some padding
  });

  @override
  State<SbStretchyHeader> createState() => _SbStretchyHeaderState();
}

class _SbStretchyHeaderState extends State<SbStretchyHeader> {
  late ScrollController _scrollController;
  double _scrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()
      ..addListener(() {
        final next = _scrollController.offset;
        // Scroll notifications fire on ticks whose offset did not change
        // (settle/edge cases); rebuilding for those was pure waste.
        if (next == _scrollOffset) return;
        setState(() {
          _scrollOffset = next;
        });
      });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expandedHeight = widget.expandedHeight.isFinite
        ? widget.expandedHeight
        : 0.0;
    final collapsedHeight = widget.collapsedHeight.isFinite
        ? widget.collapsedHeight.clamp(0.0, expandedHeight)
        : 0.0;
    // When scrollOffset is negative, we are overscrolling the top
    final double overscroll = _scrollOffset < 0 ? _scrollOffset.abs() : 0.0;

    // Total height of the header area changes if we overscroll
    final double currentHeaderHeight = (expandedHeight + overscroll).clamp(
      collapsedHeight,
      double.infinity,
    );

    // Scale factor for the background image/widget to make it zoom in as it stretches
    // A zero expandedHeight divided to Infinity, which scaled the header to
    // an Infinity-high box and asserted in layout.
    // The <= 0 guard let NaN through (NaN <= 0 is false) and the NaN
    // scaled the header box to NaN height.
    final stretchBase = expandedHeight.isFinite && expandedHeight > 0
        ? expandedHeight
        : 1.0;
    final double scale = 1.0 + (overscroll / stretchBase);

    // How much the header should slide up under the status bar when scrolling down
    // A collapsed header taller than the expanded one made the upper clamp
    // bound negative, which throws; collapse to zero travel instead.
    final double collapseTravel = expandedHeight > collapsedHeight
        ? expandedHeight - collapsedHeight
        : 0.0;
    final double headerTranslationY = _scrollOffset > 0
        ? -_scrollOffset.clamp(0.0, collapseTravel)
        : 0.0;

    return Stack(
      children: [
        // 1. The Scrollable Body Content
        // We push the content down by the expandedHeight so it starts below the header
        ListView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.only(top: expandedHeight),
          children: [widget.body],
        ),

        // 2. The Stretchy Header
        Positioned(
          top: headerTranslationY,
          left: 0,
          right: 0,
          height: currentHeaderHeight,
          child: ClipRect(
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.center,
              child: widget.header,
            ),
          ),
        ),
      ],
    );
  }
}
