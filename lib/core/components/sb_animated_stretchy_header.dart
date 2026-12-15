import 'package:flutter/material.dart';

class SbAnimatedStretchyHeader extends StatefulWidget {
  final Widget header;
  final Widget body;
  final double expandedHeight;
  final double collapsedHeight;

  const SbAnimatedStretchyHeader({
    super.key,
    required this.header,
    required this.body,
    this.expandedHeight = 300.0,
    this.collapsedHeight = kToolbarHeight,
  });

  @override
  State<SbAnimatedStretchyHeader> createState() =>
      _SbAnimatedStretchyHeaderState();
}

class _SbAnimatedStretchyHeaderState extends State<SbAnimatedStretchyHeader> {
  late ScrollController _scrollController;

  // The scroll offset lives in a ValueNotifier so scrolling only rebuilds
  // the header, not the entire body subtree on every frame.
  final ValueNotifier<double> _offset = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      _offset.value = _scrollController.offset;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expandedHeight = widget.expandedHeight.isFinite
        ? widget.expandedHeight
        : 0.0;
    // A collapsed height above the expanded one reversed clamp bounds, which
    // throws ArgumentError instead of rendering.
    final collapsedHeight = widget.collapsedHeight.isFinite
        ? widget.collapsedHeight.clamp(0.0, expandedHeight)
        : 0.0;

    return ValueListenableBuilder<double>(
      valueListenable: _offset,
      builder: (context, offset, _) {
        double currentHeight = expandedHeight;
        double scale = 1.0;

        if (offset < 0) {
          currentHeight = expandedHeight + offset.abs();
          // A zero expandedHeight (collapsing the header away entirely)
          // divided to Infinity, which scaled the image by Infinity and
          // asserted in layout instead of just showing it at its natural size.
          final stretchBase = expandedHeight <= 0 ? 1.0 : expandedHeight;
          scale = 1.0 + (offset.abs() / stretchBase);
        } else {
          currentHeight = (expandedHeight - offset).clamp(
            collapsedHeight,
            expandedHeight,
          );
        }

        return Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: currentHeight,
              child: ClipRect(
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.bottomCenter,
                  child: widget.header,
                ),
              ),
            ),

            Positioned.fill(
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: expandedHeight)),
                  SliverToBoxAdapter(
                    child: Container(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      child: widget.body,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
