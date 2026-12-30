import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// One action around the ring of an [SbAnimatedRadialMenu].
class SbRadialMenuItem {
  /// Icon painted on the small floating action button.
  final IconData icon;

  /// Invoked when the item is tapped; the menu closes first.
  final VoidCallback onTap;

  /// Button fill color; defaults to the theme's secondary color.
  final Color? color;

  /// Accessibility label for the icon-only action.
  final String? label;

  const SbRadialMenuItem({
    required this.icon,
    required this.onTap,
    this.color,
    this.label,
  });
}

/// A radial menu: a central [FloatingActionButton] with [mainIcon] that,
/// when tapped, fans [items] out around it on a circle of [radius] with an
/// ease-out-back bounce over [SBAnimations.slow].
///
/// Tapping an item closes the menu and invokes it; the main button rotates
/// 45 degrees while open. Under reduced motion the fan-out is instant.
/// Requires at least one item. Non-finite [radius] or [buttonSize] values
/// are clamped to zero.
class SbAnimatedRadialMenu extends StatefulWidget {
  /// Actions distributed evenly around the circle, starting at the top.
  final List<SbRadialMenuItem> items;

  /// Icon of the central toggle button; defaults to a plus.
  final IconData mainIcon;

  /// Fill color of the central button; defaults to the theme's primary.
  final Color? mainColor;

  /// Distance from the centre to each item; defaults to 100.
  final double radius;

  /// Diameter of the item buttons; defaults to 56.
  final double buttonSize;

  const SbAnimatedRadialMenu({
    super.key,
    required this.items,
    this.mainIcon = Icons.add,
    this.mainColor,
    this.radius = 100.0,
    this.buttonSize = 56.0,
  }) : assert(items.length > 0);

  @override
  State<SbAnimatedRadialMenu> createState() => _SbAnimatedRadialMenuState();
}

class _SbAnimatedRadialMenuState extends State<SbAnimatedRadialMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isOpen = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SBAnimations.slow,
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
          // Render child items
          ...List.generate(widget.items.length, (index) {
            final item = widget.items[index];
            // Calculate angle: evenly distributed across a full circle
            final double angle =
                (index * (2 * math.pi / widget.items.length)) - (math.pi / 2);

            return IgnorePointer(
              ignoring: !_isOpen,
              child: ExcludeSemantics(
                excluding: !_isOpen,
                child: _RadialMenuButton(
                  controller: _controller,
                  angle: angle,
                  radius: radius,
                  icon: item.icon,
                  label: item.label,
                  color: item.color ?? theme.colorScheme.secondary,
                  onTap: () {
                    _toggleMenu();
                    item.onTap();
                  },
                ),
              ),
            );
          }),

          // Render main toggle button on top
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              // Rotate the main button slightly when open (e.g. turning + into x)
              return Transform.rotate(
                angle: _controller.value * math.pi / 4,
                child: FloatingActionButton(
                  heroTag: null,
                  tooltip: _isOpen ? 'Close menu' : 'Open menu',
                  elevation: 8,
                  backgroundColor: mainBtnColor,
                  onPressed: _toggleMenu,
                  child: Icon(
                    widget.mainIcon,
                    color: theme.colorScheme.onPrimary,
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

class _RadialMenuButton extends StatelessWidget {
  final AnimationController controller;
  final double angle;
  final double radius;
  final IconData icon;
  final String? label;
  final Color color;
  final VoidCallback onTap;

  const _RadialMenuButton({
    required this.controller,
    required this.angle,
    required this.radius,
    required this.icon,
    this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        // Animate out from the center based on controller value
        // Use a spring/elastic curve for bounce
        final CurvedAnimation curve = CurvedAnimation(
          parent: controller,
          curve: Curves.easeOutBack,
        );

        final double currentRadius = curve.value * radius;
        final double dx = math.cos(angle) * currentRadius;
        final double dy = math.sin(angle) * currentRadius;

        return Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.scale(
            scale: curve.value,
            child: Opacity(
              opacity: controller.value.clamp(0.0, 1.0),
              child: Semantics(
                button: true,
                label: label ?? 'Menu item',
                onTap: onTap,
                excludeSemantics: true,
                child: FloatingActionButton.small(
                  heroTag: null, // Prevent hero tag collisions
                  tooltip: label,
                  elevation: 4,
                  backgroundColor: color,
                  onPressed: onTap,
                  child: Icon(icon, color: Colors.white),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
