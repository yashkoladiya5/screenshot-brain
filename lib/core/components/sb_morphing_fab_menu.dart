import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A morphing FAB menu: tapping the main button morphs its corner radius
/// from circle to a rounded square while rotating [primaryIcon] 45 degrees
/// (turning a plus into an X) over 400 ms, and [menuIcons] rise out above
/// it as 56 px circles of [menuColor] in a staggered ease-out-back cascade.
///
/// Tapping a menu item closes the menu and invokes the matching
/// [onMenuPressed] callback; closed items ignore pointers and stay out of
/// the semantics tree. Each item is announced with its [menuLabels] entry
/// (default "Action N"), and the toggle reads "Open menu"/"Close menu" with
/// its expanded state. Under reduced motion the morph jumps between states.
/// [menuIcons] and [onMenuPressed] must have equal length (asserted).
class SbMorphingFabMenu extends StatefulWidget {
  /// Menu action icons, closest to the FAB first; must match
  /// [onMenuPressed] one-to-one.
  final List<IconData> menuIcons;

  /// Callbacks invoked when a menu item is tapped, one per icon.
  final List<VoidCallback> onMenuPressed;

  /// Icon of the main toggle button; defaults to a plus.
  final IconData primaryIcon;

  /// Fill color of the main button; defaults to deep purple.
  final Color primaryColor;

  /// Fill color of the menu items; defaults to dark purple.
  final Color menuColor;

  /// Optional accessibility labels, one per menu icon.
  final List<String> menuLabels;

  const SbMorphingFabMenu({
    super.key,
    required this.menuIcons,
    required this.onMenuPressed,
    this.primaryIcon = Icons.add,
    this.primaryColor = const Color(0xFF6200EA),
    this.menuColor = const Color(0xFF3700B3),
    this.menuLabels = const [],
  }) : assert(
         menuIcons.length == onMenuPressed.length,
         'Icons and callbacks must match',
       );

  @override
  State<SbMorphingFabMenu> createState() => _SbMorphingFabMenuState();
}

class _SbMorphingFabMenuState extends State<SbMorphingFabMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isOpen = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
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
    if (_reduceMotion) {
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
    return SizedBox(
      width: 70, // Fixed width to accommodate the FAB
      // Height needs to be large enough to hold all the expanded items
      height: 70.0 + (widget.menuIcons.length * 70.0),
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Render the menu items first so they are behind the main FAB
          ...List.generate(widget.menuIcons.length, (index) {
            return _AnimatedMenuItem(
              controller: _controller,
              index: index,
              totalItems: widget.menuIcons.length,
              icon: widget.menuIcons[index],
              label: index < widget.menuLabels.length
                  ? widget.menuLabels[index]
                  : 'Action ${index + 1}',
              color: widget.menuColor,
              onPressed: () {
                _toggle();
                widget.onMenuPressed[index]();
              },
            );
          }),

          // The main morphing FAB
          Semantics(
            button: true,
            expanded: _isOpen,
            label: _isOpen ? 'Close menu' : 'Open menu',
            onTap: _toggle,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: _toggle,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  // Morphing shape animation:
                  // From Circle (borderRadius 35) to Rounded Rectangle (borderRadius 16)
                  final double borderRadius =
                      Tween<double>(begin: 35.0, end: 16.0)
                          .animate(
                            CurvedAnimation(
                              parent: _controller,
                              curve: Curves.easeInOut,
                            ),
                          )
                          .value;

                  // Rotation animation:
                  // From 0 to 45 degrees (pi/4) to turn '+' into 'x'
                  final double rotation =
                      Tween<double>(begin: 0.0, end: math.pi / 4)
                          .animate(
                            CurvedAnimation(
                              parent: _controller,
                              curve: Curves.easeInOutBack,
                            ),
                          )
                          .value;

                  return Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: widget.primaryColor,
                      borderRadius: BorderRadius.circular(borderRadius),
                      boxShadow: [
                        BoxShadow(
                          color: widget.primaryColor.withValues(alpha: 0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Transform.rotate(
                        angle: rotation,
                        child: Icon(
                          widget.primaryIcon,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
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

class _AnimatedMenuItem extends StatelessWidget {
  final AnimationController controller;
  final int index;
  final int totalItems;
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _AnimatedMenuItem({
    required this.controller,
    required this.index,
    required this.totalItems,
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        // Calculate the staggered interval for this specific item
        // Items closer to the bottom (lower index) appear first
        final double intervalStart = (index / totalItems) * 0.5;
        final double intervalEnd = intervalStart + 0.5;

        final Animation<double> itemAnimation = CurvedAnimation(
          parent: controller,
          curve: Interval(
            intervalStart,
            intervalEnd,
            curve: Curves.easeOutBack,
          ),
        );

        // Slide upwards translation based on index
        // index 0 is bottom-most menu item (closest to FAB)
        final double targetY = -((index + 1) * 70.0);
        final double currentY = targetY * itemAnimation.value;

        // Scale and fade
        final double scale = itemAnimation.value;
        final double opacity = itemAnimation.value.clamp(0.0, 1.0);

        return Transform.translate(
          offset: Offset(0, currentY),
          child: IgnorePointer(
            ignoring: controller.value == 0,
            child: ExcludeSemantics(
              excluding: controller.value == 0,
              child: Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: opacity,
                  child: Semantics(
                    button: true,
                    label: label,
                    onTap: onPressed,
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: onPressed,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(icon, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
