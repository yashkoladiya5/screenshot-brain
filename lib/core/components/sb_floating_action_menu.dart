import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One row of a [SbFloatingActionMenu]: a label chip beside a small
/// FloatingActionButton.
class SbFloatingActionMenuItem {
  /// The icon painted inside the small FAB.
  final IconData icon;

  /// The row's visible label, tooltip and screen-reader label.
  final String label;

  /// Called when the row is tapped; the menu closes first.
  final VoidCallback onTap;

  /// Fill color of the small FAB; defaults to `colorScheme.primary`.
  final Color? color;

  const SbFloatingActionMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });
}

/// A vertical speed-dial menu: a column of labeled [items] stacked above a
/// main FloatingActionButton that toggles them with a scale-and-rotate
/// animation.
///
/// Rows collapse their layout height while closed (no invisible gaps) and
/// are removed from semantics and hit testing until the menu opens. When the
/// platform requests reduced motion the open/close state snaps instead of
/// animating. Hero tags are unique per menu instance so two menus on one
/// screen cannot collide during route transitions.
class SbFloatingActionMenu extends StatefulWidget {
  /// The rows to render, top to bottom, above the main button.
  final List<SbFloatingActionMenuItem> items;

  /// The icon shown on the main button while closed; defaults to
  /// `Icons.add_rounded`.
  final IconData mainIcon;

  /// The icon shown on the main button while open; defaults to
  /// `Icons.close_rounded`.
  final IconData activeIcon;

  const SbFloatingActionMenu({
    super.key,
    required this.items,
    this.mainIcon = Icons.add_rounded,
    this.activeIcon = Icons.close_rounded,
  });

  @override
  State<SbFloatingActionMenu> createState() => _SbFloatingActionMenuState();
}

class _SbFloatingActionMenuState extends State<SbFloatingActionMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _expandAnimation;
  late Animation<double> _rotateAnimation;

  bool _isOpen = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    _rotateAnimation = Tween<double>(
      begin: 0.0,
      end: 0.5,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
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
    final colorScheme = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ...List.generate(widget.items.length, (index) {
          final item = widget.items[index];
          final itemColor = item.color ?? colorScheme.primary;

          return IgnorePointer(
            ignoring: !_isOpen,
            child: ExcludeSemantics(
              excluding: !_isOpen,
              child: ScaleTransition(
                scale: _expandAnimation,
                // ScaleTransition scales the paint only — the rows kept
                // their layout height while closed, leaving a column of
                // invisible gaps above the FAB. heightFactor collapses the
                // space in sync with the expand animation. The AnimatedBuilder
                // is required: heightFactor is a layout property, and reading
                // the animation value inside a plain build would freeze it at
                // the value from the last rebuild (items stayed collapsed and
                // un-tappable after expanding).
                child: AnimatedBuilder(
                  animation: _expandAnimation,
                  builder: (context, child) => Align(
                    heightFactor: _expandAnimation.value.clamp(0.0, 1.0),
                    child: child,
                  ),
                  child: Padding(
                  padding: const EdgeInsets.only(bottom: SBSpacing.md),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SBSpacing.sm,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(SBRadius.sm),
                          boxShadow: [
                            BoxShadow(
                              color: colorScheme.shadow.withValues(alpha: 0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          item.label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: SBSpacing.sm),
                      FloatingActionButton.small(
                        // Two menus on one screen shared 'fab_$index' and
                        // 'fab_main', which crashes hero flights between routes.
                        heroTag: 'fab_${identityHashCode(this)}_$index',
                        tooltip: item.label,
                        onPressed: () {
                          _toggleMenu();
                          item.onTap();
                        },
                        backgroundColor: itemColor,
                        foregroundColor: colorScheme.onPrimary,
                        child: Icon(item.icon),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
        Semantics(
          button: true,
          expanded: _isOpen,
          child: FloatingActionButton(
            heroTag: 'fab_main_${identityHashCode(this)}',
            tooltip: _isOpen ? 'Close actions' : 'Open actions',
            onPressed: _toggleMenu,
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            child: RotationTransition(
              turns: _rotateAnimation,
              child: Icon(_isOpen ? widget.activeIcon : widget.mainIcon),
            ),
          ),
        ),
      ],
    );
  }
}
