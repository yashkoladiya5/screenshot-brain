import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A fold-out list: tapping [header] unfolds [items] one by one in 3D —
/// each item rotates down from -90 degrees around its top edge over a
/// staggered slice of a 600 ms ease-out-cubic animation, its height
/// expanding as it flattens.
///
/// Each item is forced to [itemHeight] with a [backgroundColor] fill and a
/// bottom-edge shadow that fades as it unfolds. While collapsed the items
/// are out of the focus and semantics trees. Under reduced motion the fold
/// snaps, and a non-finite or non-positive [itemHeight] renders as zero. The
/// header is announced as a button with its expanded state.
class SbFoldableList extends StatefulWidget {
  /// The rows revealed when the list unfolds.
  final List<Widget> items;

  /// The always-visible tappable header that toggles the fold.
  final Widget header;

  /// Height of each row; defaults to 60.
  final double itemHeight;

  /// Theme-resolved when null; a hardcoded white bar stayed white in the
  /// dark theme.
  final Color? backgroundColor;

  const SbFoldableList({
    super.key,
    required this.items,
    required this.header,
    this.itemHeight = 60.0,
    this.backgroundColor,
  });

  @override
  State<SbFoldableList> createState() => _SbFoldableListState();
}

class _SbFoldableListState extends State<SbFoldableList>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isExpanded = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
    if (_reduceMotion) {
      _controller.value = _isExpanded ? 1.0 : 0.0;
    } else if (_isExpanded) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundColor = widget.backgroundColor ?? theme.colorScheme.surface;
    final itemHeight = widget.itemHeight.isFinite && widget.itemHeight > 0
        ? widget.itemHeight
        : 0.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The Header that triggers the fold
        Semantics(
          button: true,
          expanded: _isExpanded,
          onTap: _toggle,
          child: GestureDetector(onTap: _toggle, child: widget.header),
        ),

        // The folding items. While collapsed the content is still in the
        // tree, so keep it out of focus and the semantics tree.
        IgnorePointer(
          ignoring: !_isExpanded,
          child: ExcludeSemantics(
            excluding: !_isExpanded,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: List.generate(widget.items.length, (index) {
                    // Calculate stagger so items fold out one by one
                    final double start = (index / widget.items.length) * 0.5;
                    final double end = start + 0.5;

                    final Animation<double> foldAnim = CurvedAnimation(
                      parent: _controller,
                      curve: Interval(start, end, curve: Curves.easeOutCubic),
                    );

                    if (foldAnim.value == 0) return const SizedBox.shrink();

                    // Rotate around the top edge (X-axis)
                    // When 0: rotated -90 degrees (folded flat, invisible)
                    // When 1: rotated 0 degrees (fully unfolded)
                    final double angle = (1.0 - foldAnim.value) * -math.pi / 2;

                    return Transform(
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.002) // Perspective
                        ..rotateX(angle),
                      alignment: FractionalOffset.topCenter,
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: foldAnim
                            .value, // Compress height to simulate folding out
                        child: Container(
                          height: itemHeight,
                          decoration: BoxDecoration(
                            color: backgroundColor,
                            // Add shadow to bottom edge to give depth during folding
                            boxShadow: [
                              if (foldAnim.value < 1.0)
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.1 * (1.0 - foldAnim.value),
                                  ),
                                  blurRadius: 4,
                                  offset: const Offset(0, 4),
                                ),
                            ],
                          ),
                          child: widget.items[index],
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
