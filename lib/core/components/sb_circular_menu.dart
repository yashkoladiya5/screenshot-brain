import 'package:flutter/material.dart';
import 'dart:math' as math;

/// One action around the ring of an [SbCircularMenu].
class SbCircularMenuItem {
  /// Icon painted in the item circle.
  final IconData icon;

  /// Invoked when the item is tapped; the menu closes first.
  final VoidCallback onTap;

  /// Item circle fill; defaults to the theme's surface.
  final Color? color;

  /// Icon color; defaults to the theme's primary.
  final Color? iconColor;

  /// Accessibility label for the icon-only action.
  final String? label;

  const SbCircularMenuItem({
    required this.icon,
    required this.onTap,
    this.color,
    this.iconColor,
    this.label,
  });
}

/// A circular menu: a central toggle button (a plus that rotates 135
/// degrees into an X) that, when tapped, fans [items] out around it on a
/// circle of [radius] over 300 ms with an ease-out-back bounce and a
/// staggered scale/fade per item.
///
/// Items start at 12 o'clock and are evenly spaced; tapping an item closes
/// the menu and invokes it. Closed items are inert and hidden from screen
/// readers. Under reduced motion the fan-out is instant. Requires at least
/// one item; non-finite [radius], [itemSize] or [toggleSize] values clamp to
/// zero.
class SbCircularMenu extends StatefulWidget {
  /// Actions distributed around the circle; must not be empty.
  final List<SbCircularMenuItem> items;

  /// Distance from the centre to each item; defaults to 100.
  final double radius;

  /// Fill color of the central toggle; defaults to the theme's primary.
  final Color? toggleButtonColor;

  /// Icon color of the central toggle; defaults to on-primary.
  final Color? toggleButtonIconColor;

  /// Diameter of each item circle; defaults to 48.
  final double itemSize;

  /// Diameter of the central toggle; defaults to 56.
  final double toggleSize;

  const SbCircularMenu({
    super.key,
    required this.items,
    this.radius = 100.0,
    this.toggleButtonColor,
    this.toggleButtonIconColor,
    this.itemSize = 48.0,
    this.toggleSize = 56.0,
  }) : assert(items.length > 0);

  @override
  State<SbCircularMenu> createState() => _SbCircularMenuState();
}

class _SbCircularMenuState extends State<SbCircularMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _isOpen = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInBack,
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
      if (_reduceMotion) {
        _controller.value = _isOpen ? 1.0 : 0.0;
      } else if (_isOpen) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final toggleColor = widget.toggleButtonColor ?? theme.colorScheme.primary;
    final toggleIconColor =
        widget.toggleButtonIconColor ?? theme.colorScheme.onPrimary;

    // We create a bounding box large enough to hold the expanded menu
    final radius = widget.radius.isFinite && widget.radius > 0
        ? widget.radius
        : 0.0;
    final itemSize = widget.itemSize.isFinite && widget.itemSize > 0
        ? widget.itemSize
        : 0.0;
    final toggleSize = widget.toggleSize.isFinite && widget.toggleSize > 0
        ? widget.toggleSize
        : 0.0;
    final double boxSize = (radius + itemSize) * 2;

    return SizedBox(
      width: boxSize,
      height: boxSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The Items
          ...List.generate(widget.items.length, (index) {
            final item = widget.items[index];
            final itemBg = item.color ?? theme.colorScheme.surface;
            final itemFg = item.iconColor ?? theme.colorScheme.primary;

            // Calculate angle. If only 1 item, put it on top.
            // If multiple, spread them evenly in a circle.
            // Note: subtracting pi/2 to start at the top (12 o'clock)
            final double angle = widget.items.length == 1
                ? -math.pi / 2
                : -math.pi / 2 + (index * (2 * math.pi / widget.items.length));

            return IgnorePointer(
              ignoring: !_isOpen,
              child: ExcludeSemantics(
                excluding: !_isOpen,
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    // Calculate position based on radius and animation progress
                    final double currentRadius = radius * _animation.value;
                    final double dx = math.cos(angle) * currentRadius;
                    final double dy = math.sin(angle) * currentRadius;

                    // Add staggered scale and fade effect
                    final double itemProgress =
                        (_animation.value - (index * 0.1)).clamp(0.0, 1.0);

                    return Transform.translate(
                      offset: Offset(dx, dy),
                      child: Transform.scale(
                        scale: itemProgress,
                        child: Opacity(opacity: itemProgress, child: child),
                      ),
                    );
                  },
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
                      child: Container(
                        width: itemSize,
                        height: itemSize,
                        decoration: BoxDecoration(
                          color: itemBg,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(
                          item.icon,
                          color: itemFg,
                          size: itemSize * 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),

          // The Central Toggle Button
          AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              return Transform.rotate(
                angle:
                    _animation.value *
                    math.pi *
                    0.75, // Rotate 135 degrees to form an 'X'
                child: child,
              );
            },
            child: Semantics(
              button: true,
              expanded: _isOpen,
              label: _isOpen ? 'Close menu' : 'Open menu',
              onTap: _toggleMenu,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: _toggleMenu,
                child: Container(
                  width: toggleSize,
                  height: toggleSize,
                  decoration: BoxDecoration(
                    color: toggleColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: toggleColor.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    color: toggleIconColor,
                    size: toggleSize * 0.6,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
