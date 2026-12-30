import 'package:flutter/material.dart';
import 'dart:math' as math;

/// One action of an [SbGooeyMenu]: an [icon], the [onTap] invoked after the
/// menu closes, an optional blob [color] (defaults to the theme's secondary)
/// and an optional accessibility [label] for the icon-only button.
class SbGooeyMenuItem {
  /// Icon painted in white over the item blob.
  final IconData icon;

  /// Invoked when the item is tapped; the menu closes first.
  final VoidCallback onTap;

  /// Fill color of the item blob; defaults to the theme's secondary.
  final Color? color;

  /// Accessibility label for the icon-only action.
  final String? label;

  const SbGooeyMenuItem({
    required this.icon,
    required this.onTap,
    this.color,
    this.label,
  });
}

/// A gooey radial menu: a central [mainIcon] button (which rotates 45
/// degrees into an X while open) that fans [items] out on a circle of
/// [radius] with a staggered elastic bounce over 600 ms, while an alpha-
/// thresholded color filter merges the blobs into a liquid shape.
///
/// Items start at 12 o'clock and are spaced evenly; tapping an item closes
/// the menu and invokes it. Closed items ignore pointers and are hidden from
/// screen readers; the toggle is announced as "Open menu"/"Close menu" with
/// its expanded state. Under reduced motion the fan-out snaps. The box is
/// sized radius*2 + buttonSize, and non-finite or non-positive [radius] or
/// [buttonSize] render as zero. Requires at least one item.
class SbGooeyMenu extends StatefulWidget {
  /// Actions distributed around the circle; must not be empty.
  final List<SbGooeyMenuItem> items;

  /// Icon of the central toggle button; defaults to a plus.
  final IconData mainIcon;

  /// Fill color of the central blob; defaults to the theme's primary.
  final Color? mainColor;

  /// Distance from the centre to each item; defaults to 80.
  final double radius;

  /// Diameter of the central button; items are 80% of this. Defaults to 56.
  final double buttonSize;

  const SbGooeyMenu({
    super.key,
    required this.items,
    this.mainIcon = Icons.add,
    this.mainColor,
    this.radius = 80.0,
    this.buttonSize = 56.0,
  }) : assert(items.length > 0);

  @override
  State<SbGooeyMenu> createState() => _SbGooeyMenuState();
}

class _SbGooeyMenuState extends State<SbGooeyMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isOpen = false;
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

  void _toggleMenu() {
    setState(() {
      _isOpen = !_isOpen;
    });

    if (_reduceMotion) {
      _controller.value = _isOpen ? 1.0 : 0.0;
    } else if (_isOpen) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mainBtnColor = widget.mainColor ?? theme.colorScheme.primary;
    final radius = widget.radius.isFinite && widget.radius > 0
        ? widget.radius
        : 0.0;
    final buttonSize = widget.buttonSize.isFinite && widget.buttonSize > 0
        ? widget.buttonSize
        : 0.0;

    return SizedBox(
      width: radius * 2 + buttonSize,
      height: radius * 2 + buttonSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. The Gooey Background filter
          // This applies a blur and then sharpens the alpha channel to create a liquid merge effect
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      1, 0, 0, 0, 0,
                      0, 1, 0, 0, 0,
                      0, 0, 1, 0, 0,
                      0,
                      0,
                      0,
                      20,
                      -1000, // Alpha thresholding (sharpens blurred edges)
                    ]),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // The central blob
                        Container(
                          width: buttonSize,
                          height: buttonSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: mainBtnColor,
                          ),
                        ),

                        // The escaping child blobs
                        ...List.generate(widget.items.length, (index) {
                          // Angle based on items
                          final double angle =
                              (index * (2 * math.pi / widget.items.length)) -
                              (math.pi / 2);

                          // Use an elastic curve for the gooey stretch
                          final CurvedAnimation curve = CurvedAnimation(
                            parent: _controller,
                            curve: Interval(
                              (index / widget.items.length) *
                                  0.5, // Stagger start times
                              1.0,
                              curve: Curves.elasticOut,
                            ),
                          );

                          final double currentRadius = curve.value * radius;
                          final double dx = math.cos(angle) * currentRadius;
                          final double dy = math.sin(angle) * currentRadius;

                          return Transform.translate(
                            offset: Offset(dx, dy),
                            child: Container(
                              width: buttonSize * 0.8,
                              height: buttonSize * 0.8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    widget.items[index].color ??
                                    theme.colorScheme.secondary,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),

          // 2. The Interactive Icons (no blur, positioned exactly over the blobs)
          ...List.generate(widget.items.length, (index) {
            final item = widget.items[index];
            final double angle =
                (index * (2 * math.pi / widget.items.length)) - (math.pi / 2);

            return IgnorePointer(
              ignoring: !_isOpen,
              child: ExcludeSemantics(
                excluding: !_isOpen,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final CurvedAnimation curve = CurvedAnimation(
                      parent: _controller,
                      curve: Interval(
                        (index / widget.items.length) * 0.5,
                        1.0,
                        curve: Curves.elasticOut,
                      ),
                    );

                    final double currentRadius = curve.value * radius;
                    final double dx = math.cos(angle) * currentRadius;
                    final double dy = math.sin(angle) * currentRadius;

                    return Transform.translate(
                      offset: Offset(dx, dy),
                      child: Transform.scale(
                        scale: curve.value.clamp(
                          0.0,
                          1.0,
                        ), // Don't let icon get too big during elastic bounce
                        child: Opacity(
                          opacity: curve.value.clamp(0.0, 1.0),
                          child: Semantics(
                            button: true,
                            label: item.label ?? 'Menu item',
                            onTap: () {
                              _toggleMenu();
                              item.onTap();
                            },
                            excludeSemantics: true,
                            child: GestureDetector(
                              onTap: () {
                                _toggleMenu();
                                item.onTap();
                              },
                              child: SizedBox(
                                width: buttonSize * 0.8,
                                height: buttonSize * 0.8,
                                child: Icon(
                                  item.icon,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),

          // 3. Main Center Icon
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.rotate(
                angle: _controller.value * math.pi / 4, // Rotate to make X
                child: Semantics(
                  button: true,
                  expanded: _isOpen,
                  label: _isOpen ? 'Close menu' : 'Open menu',
                  onTap: _toggleMenu,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: _toggleMenu,
                    child: Container(
                      width: buttonSize,
                      height: buttonSize,
                      color: Colors.transparent, // Capture taps
                      child: Icon(
                        widget.mainIcon,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
