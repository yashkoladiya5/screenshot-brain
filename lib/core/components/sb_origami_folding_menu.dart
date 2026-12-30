import 'package:flutter/material.dart';
import 'dart:math' as math;

/// An origami-style folding menu: tapping [closedWidget] (the header)
/// unfolds [menuItems] one after another over [animationDuration] — each
/// panel rotating open from a flat 90-degree fold around its top edge with
/// a 3D perspective, a height that grows as it flattens, an easing-in fade
/// and a darkening shadow, in a staggered cascade.
///
/// Even and odd panels fold to opposite sides so the stack reads like
/// creased paper. A negative [animationDuration] is clamped to zero, and
/// non-finite or non-positive [width]/[itemHeight] render as zero. Closed
/// panels ignore pointers and stay out of the semantics tree; the header is
/// announced as a "Toggle menu" button with its expanded state. Under reduced
/// motion the fold jumps between states.
class SbOrigamiFoldingMenu extends StatefulWidget {
  /// The panels revealed when the menu opens, in fold order.
  final List<Widget> menuItems;

  /// The always-visible header/toggle button.
  final Widget closedWidget;

  /// Height of the header and of each panel when fully open; defaults to 60.
  final double itemHeight;

  /// Width of the header and panels; defaults to 250.
  final double width;

  /// Length of one full open/close cycle; defaults to 800 ms.
  final Duration animationDuration;

  const SbOrigamiFoldingMenu({
    super.key,
    required this.menuItems,
    required this.closedWidget,
    this.itemHeight = 60.0,
    this.width = 250.0,
    this.animationDuration = const Duration(milliseconds: 800),
  });

  @override
  State<SbOrigamiFoldingMenu> createState() => _SbOrigamiFoldingMenuState();
}

class _SbOrigamiFoldingMenuState extends State<SbOrigamiFoldingMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isOpen = false;

  static Duration _safeDuration(Duration value) =>
      value.isNegative ? Duration.zero : value;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _safeDuration(widget.animationDuration),
    );
  }

  @override
  void didUpdateWidget(SbOrigamiFoldingMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationDuration != oldWidget.animationDuration) {
      _controller.duration = _safeDuration(widget.animationDuration);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = _isOpen ? 0.0 : 1.0;
    } else if (_isOpen) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
    setState(() {
      _isOpen = !_isOpen;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final itemHeight = widget.itemHeight.isFinite && widget.itemHeight > 0
        ? widget.itemHeight
        : 0.0;
    return SizedBox(
      width: width,
      // Provide enough height for the closed widget plus all items dropping down
      // If closed, it just takes up itemHeight.
      height: itemHeight * (widget.menuItems.length + 1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The top header/toggle button
          Semantics(
            button: true,
            expanded: _isOpen,
            label: 'Toggle menu',
            onTap: _toggleMenu,
            child: GestureDetector(
              onTap: _toggleMenu,
              child: SizedBox(
                width: width,
                height: itemHeight,
                child: widget.closedWidget,
              ),
            ),
          ),

          // The folding items
          ...List.generate(widget.menuItems.length, (index) {
            return IgnorePointer(
              ignoring: !_isOpen,
              child: ExcludeSemantics(
                excluding: !_isOpen,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    // Calculate when this specific item should start animating
                    // We want a cascading effect, so item 0 unfolds first, then item 1, etc.
                    final double totalItems = widget.menuItems.length
                        .toDouble();
                    final double delay = (index / totalItems) * 0.5;
                    const double duration = 0.5;

                    final Animation<double> itemAnimation = CurvedAnimation(
                      parent: _controller,
                      curve: Interval(
                        delay,
                        (delay + duration).clamp(0.0, 1.0),
                        curve: Curves.easeOutCubic,
                      ),
                    );

                    // Origami fold math: folded flat (90 degrees) to unfolded.
                    final double foldAngle =
                        (1.0 - itemAnimation.value) * (math.pi / 2);
                    final bool isEven = index % 2 == 0;
                    final double rotationAngle = isEven
                        ? -foldAngle
                        : foldAngle;
                    const FractionalOffset alignment =
                        FractionalOffset.topCenter;
                    final double currentHeight =
                        itemHeight * itemAnimation.value;
                    final double opacity = itemAnimation.value.clamp(0.0, 1.0);
                    final double shadowIntensity =
                        (1.0 - itemAnimation.value) * 0.5;

                    return Transform(
                      alignment: alignment,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.002)
                        ..rotateX(rotationAngle),
                      child: Opacity(
                        opacity: opacity,
                        child: SizedBox(
                          width: width,
                          height: currentHeight,
                          child: Stack(
                            children: [
                              widget.menuItems[index],
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: Container(
                                    color: Colors.black.withValues(
                                      alpha: shadowIntensity,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
