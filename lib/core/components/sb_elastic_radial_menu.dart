import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A radial menu: [menuItems] fly out from a central [centerButton] along
/// evenly spaced angles with an elastic-out curve, scaling and fading in as
/// they travel. Tapping the center button (or anywhere in the field while
/// open) toggles the menu; the center button rotates 45 degrees as it opens
/// and is announced as an expanded/collapsed button.
///
/// Items are removed from hit testing and semantics while closed. A
/// negative [animationDuration] is treated as zero; non-finite or
/// non-positive [radius], [menuItemSize] and [centerButtonSize] collapse to
/// zero. Under reduced motion the open/close state snaps.
class SbElasticRadialMenu extends StatefulWidget {
  /// The items to arrange around the center button, in order.
  final List<Widget> menuItems;

  /// The toggle button at the center of the ring.
  final Widget centerButton;

  /// The distance items travel from the center; defaults to `120`.
  final double radius;

  /// The open/close animation length; defaults to 400 ms.
  final Duration animationDuration;

  /// The center button's width and height; defaults to `70`.
  final double centerButtonSize;

  /// Each menu item's width and height; defaults to `50`.
  final double menuItemSize;

  /// The field's background fill; defaults to transparent.
  final Color backgroundColor;

  const SbElasticRadialMenu({
    super.key,
    required this.menuItems,
    required this.centerButton,
    this.radius = 120.0,
    this.animationDuration = const Duration(milliseconds: 400),
    this.centerButtonSize = 70.0,
    this.menuItemSize = 50.0,
    this.backgroundColor = Colors.transparent,
  });

  @override
  State<SbElasticRadialMenu> createState() => _SbElasticRadialMenuState();
}

class _SbElasticRadialMenuState extends State<SbElasticRadialMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isOpen = false;
  bool _reduceMotion = false;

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
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant SbElasticRadialMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationDuration != oldWidget.animationDuration) {
      _controller.duration = _safeDuration(widget.animationDuration);
      if (_isOpen && !_reduceMotion && !_controller.isAnimating) {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    final willOpen = !_isOpen;
    setState(() {
      _isOpen = willOpen;
    });
    if (_reduceMotion) {
      _controller.value = willOpen ? 1.0 : 0.0;
    } else if (willOpen) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius.isFinite && widget.radius > 0
        ? widget.radius
        : 0.0;
    final itemSize = widget.menuItemSize.isFinite && widget.menuItemSize > 0
        ? widget.menuItemSize
        : 0.0;
    final centerSize =
        widget.centerButtonSize.isFinite && widget.centerButtonSize > 0
        ? widget.centerButtonSize
        : 0.0;
    return Container(
      color: widget.backgroundColor,
      width: (radius * 2) + itemSize,
      height: (radius * 2) + itemSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_isOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: _toggleMenu,
                behavior: HitTestBehavior.opaque,
                child: Container(color: Colors.transparent),
              ),
            ),

          ...List.generate(widget.menuItems.length, (index) {
            final double angle =
                (2 * math.pi / widget.menuItems.length) * index;
            final double adjustedAngle = angle - (math.pi / 2);

            return IgnorePointer(
              ignoring: !_isOpen,
              child: ExcludeSemantics(
                excluding: !_isOpen,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final double curvedValue = Curves.elasticOut.transform(
                      _controller.value,
                    );

                    final double currentRadius = radius * curvedValue;
                    final double x = currentRadius * math.cos(adjustedAngle);
                    final double y = currentRadius * math.sin(adjustedAngle);

                    final double opacity = (_controller.value * 2).clamp(
                      0.0,
                      1.0,
                    );

                    final double scale = (_controller.value * 1.5).clamp(
                      0.0,
                      1.0,
                    );

                    return Transform.translate(
                      offset: Offset(x, y),
                      child: Transform.scale(
                        scale: scale,
                        child: Opacity(
                          opacity: opacity,
                          child: SizedBox(
                            width: itemSize,
                            height: itemSize,
                            child: widget.menuItems[index],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),

          Semantics(
            button: true,
            expanded: _isOpen,
            label: _isOpen ? 'Close menu' : 'Open menu',
            onTap: _toggleMenu,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: _toggleMenu,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final double rotation = _controller.value * (math.pi / 4);

                  return Transform.rotate(
                    angle: rotation,
                    child: SizedBox(
                      width: centerSize,
                      height: centerSize,
                      child: widget.centerButton,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
