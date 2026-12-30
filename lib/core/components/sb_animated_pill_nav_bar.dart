import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One tab of an [SbAnimatedPillNavBar]: an [icon] (or [activeIcon] when
/// selected) plus a [title] revealed on the selected tab.
class SbNavBarItem {
  /// Icon shown when the tab is not selected.
  final IconData icon;

  /// Optional icon shown instead when the tab is selected.
  final IconData? activeIcon;

  /// Tab title; shown next to the icon when selected and used as the
  /// screen-reader label.
  final String title;

  const SbNavBarItem({
    required this.icon,
    this.activeIcon,
    required this.title,
  });
}

/// A bottom navigation bar of pill-shaped tabs: the selected tab grows a
/// translucent [activeColor] wash, swaps to its [SbNavBarItem.activeIcon]
/// and reveals its title, all animated over [SBAnimations.slow] (instantly
/// under reduced motion).
///
/// Tapping a tab calls [onItemSelected] with its index; [currentIndex] is
/// clamped into range. Colors default to theme surface/primary/onSurfaceVariant
/// so dark mode works out of the box. Each tab is exposed to screen readers
/// as a selected/unselected button labelled with its title.
class SbAnimatedPillNavBar extends StatefulWidget {
  /// The tabs, laid out edge to edge.
  final List<SbNavBarItem> items;

  /// Index of the selected tab; clamped into the items range.
  final int currentIndex;

  /// Called with the tapped tab's index.
  final ValueChanged<int> onItemSelected;

  /// Theme-resolved when null; hardcoded white/purple ignored dark mode.
  final Color? backgroundColor;
  final Color? activeColor;
  final Color? inactiveColor;

  const SbAnimatedPillNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onItemSelected,
    this.backgroundColor,
    this.activeColor,
    this.inactiveColor,
  });

  @override
  State<SbAnimatedPillNavBar> createState() => _SbAnimatedPillNavBarState();
}

class _SbAnimatedPillNavBarState extends State<SbAnimatedPillNavBar> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final backgroundColor = widget.backgroundColor ?? colorScheme.surface;
    final activeColor = widget.activeColor ?? colorScheme.primary;
    final inactiveColor = widget.inactiveColor ?? colorScheme.onSurfaceVariant;
    final selectedIndex = widget.items.isEmpty
        ? 0
        : widget.currentIndex.clamp(0, widget.items.length - 1);
    final duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : SBAnimations.slow;
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(widget.items.length, (index) {
          final isSelected = selectedIndex == index;
          final item = widget.items[index];

          return Semantics(
            button: true,
            selected: isSelected,
            label: item.title,
            onTap: () => widget.onItemSelected(index),
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => widget.onItemSelected(index),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 10.0,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? activeColor.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20.0),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected ? item.activeIcon ?? item.icon : item.icon,
                      color: isSelected ? activeColor : inactiveColor,
                      size: 24,
                    ),
                    AnimatedSize(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: SizedBox(
                        width: isSelected ? null : 0,
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: isSelected ? 8.0 : 0.0,
                          ),
                          child: Text(
                            item.title,
                            overflow: TextOverflow.clip,
                            maxLines: 1,
                            style: TextStyle(
                              color: activeColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
