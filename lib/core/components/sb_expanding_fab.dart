import 'package:flutter/material.dart';
import '../design/tokens.dart';
import 'dart:math' as math;

/// One action in a [SbExpandingFab]: a small circular button that fans out
/// from the main FAB when it opens.
class SbExpandingFabItem {
  /// The icon painted inside the action button.
  final IconData icon;

  /// The action's screen-reader label and tooltip.
  final String label;

  /// Called when the action is tapped; the menu closes first.
  final VoidCallback onTap;

  /// Optional fill color for the button; when null the button uses
  /// `colorScheme.surface` with a primary-colored icon, and when set the
  /// icon is painted white.
  final Color? color;

  const SbExpandingFabItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });
}

/// A floating action button that, when tapped, fans its [items] out along a
/// quarter arc from directly right of itself to directly above it, over a
/// dimmed backdrop.
///
/// The main icon rotates 45 degrees while open, the backdrop closes the menu
/// on tap, and every animation is skipped (state snapped) when the platform
/// requests reduced motion. A non-positive or non-finite [distance] keeps
/// the actions stacked on the main button.
class SbExpandingFab extends StatefulWidget {
  /// The icon shown on the main button; defaults to `Icons.add_rounded`.
  final IconData mainIcon;

  /// The actions to fan out, ordered along the arc.
  final List<SbExpandingFabItem> items;

  /// The maximum travel distance of each action from the main button;
  /// defaults to `70`.
  final double distance;

  /// Fill color of the main button; defaults to `colorScheme.primary`.
  final Color? backgroundColor;

  /// Icon color of the main button; defaults to `colorScheme.onPrimary`.
  final Color? iconColor;

  const SbExpandingFab({
    super.key,
    this.mainIcon = Icons.add_rounded,
    required this.items,
    this.distance = 70.0,
    this.backgroundColor,
    this.iconColor,
  });

  @override
  State<SbExpandingFab> createState() => _SbExpandingFabState();
}

class _SbExpandingFabState extends State<SbExpandingFab>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _expandAnimation;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      value: 0.0,
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
    _expandAnimation = CurvedAnimation(
      curve: Curves.fastOutSlowIn,
      reverseCurve: Curves.easeOutQuad,
      parent: _controller,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _isOpen = !_isOpen;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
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
    final colorScheme = theme.colorScheme;

    final bg = widget.backgroundColor ?? colorScheme.primary;
    final fg = widget.iconColor ?? colorScheme.onPrimary;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final distance = widget.distance.isFinite && widget.distance > 0
        ? widget.distance
        : 0.0;

    return Stack(
      alignment: Alignment.bottomRight,
      clipBehavior: Clip.none,
      children: [
        // Background overlay when open
        if (_isOpen || _controller.isAnimating)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return IgnorePointer(
                  ignoring: !_isOpen,
                  child: Semantics(
                    button: true,
                    label: 'Close quick actions',
                    onTap: _toggle,
                    child: GestureDetector(
                      onTap: _toggle,
                      child: Container(
                        color: Colors.black.withValues(
                          alpha: 0.2 * _expandAnimation.value,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

        ..._buildExpandingActionButtons(colorScheme, distance),
        _buildTapToOpenFab(bg, fg, reduceMotion),
      ],
    );
  }

  Widget _buildTapToOpenFab(Color bg, Color fg, bool reduceMotion) {
    return IgnorePointer(
      ignoring: false,
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 250),
        transformAlignment: Alignment.center,
        transform: Matrix4.rotationZ(_isOpen ? math.pi / 4 : 0),
        child: FloatingActionButton(
          tooltip: _isOpen ? 'Close quick actions' : 'Open quick actions',
          onPressed: _toggle,
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 4.0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SBRadius.xl),
          ),
          child: Icon(widget.mainIcon, size: 28),
        ),
      ),
    );
  }

  List<Widget> _buildExpandingActionButtons(
    ColorScheme colorScheme,
    double distance,
  ) {
    final children = <Widget>[];
    final count = widget.items.length;
    // A single item has no angular step; dividing by count - 1 produced
    // Infinity and placed the only action at an unusable offset.
    final step = count <= 1 ? 0.0 : 90.0 / (count - 1);

    for (int i = 0; i < count; i++) {
      final angleInDegrees = step * i;
      final item = widget.items[i];

      // The Positioned computed by _ExpandingActionButton must be a direct
      // child of the Stack; wrapping it in Semantics/IgnorePointer put a
      // ParentDataWidget under a non-Stack ancestor and crashed layout. The
      // wrappers now live inside the button's child slot instead.
      children.add(
        _ExpandingActionButton(
          directionInDegrees: angleInDegrees,
          maxDistance: distance,
          progress: _expandAnimation,
          child: IgnorePointer(
            ignoring: !_isOpen,
            child: ExcludeSemantics(
              excluding: !_isOpen,
              child: Semantics(
                button: true,
                label: item.label,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      _toggle();
                      item.onTap();
                    },
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: item.color ?? colorScheme.surface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        item.icon,
                        color: item.color != null
                            ? Colors.white
                            : colorScheme.primary,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return children;
  }
}

class _ExpandingActionButton extends StatelessWidget {
  final double directionInDegrees;
  final double maxDistance;
  final Animation<double> progress;
  final Widget child;

  const _ExpandingActionButton({
    required this.directionInDegrees,
    required this.maxDistance,
    required this.progress,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) {
        final offset = Offset.fromDirection(
          directionInDegrees * (math.pi / 180.0),
          progress.value * maxDistance,
        );
        return Positioned(
          right: 4.0 + offset.dx,
          bottom: 4.0 + offset.dy,
          child: Transform.scale(
            scale: progress.value,
            child: Opacity(opacity: progress.value, child: child),
          ),
        );
      },
      child: child,
    );
  }
}
