import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One tab of an [SbExpandingBottomBar]: an [icon], a [label] revealed when
/// selected, and the [activeColor] used for the selection pill, icon and
/// label.
class SbExpandingBottomBarItem {
  /// Icon shown in the tab.
  final IconData icon;

  /// Tab title, shown beside the icon only while selected and used as the
  /// screen-reader label.
  final String label;

  /// Accent color of the tab when selected.
  final Color activeColor;

  const SbExpandingBottomBarItem({
    required this.icon,
    required this.label,
    required this.activeColor,
  });
}

/// A bottom navigation bar whose selected tab expands: the chosen tab grows
/// a translucent [SbExpandingBottomBarItem.activeColor] pill and reveals its
/// label next to the icon, animated over 300 ms with an ease-out-quint
/// curve (instantly under reduced motion).
///
/// Tapping a tab calls [onItemSelected] with its index; [currentIndex] is
/// clamped into range and [backgroundColor] defaults to the theme's surface.
/// Each tab is announced to screen readers as a selected/unselected button
/// labelled with its title. Requires 2-5 items (asserted) and renders
/// nothing while empty.
class SbExpandingBottomBar extends StatelessWidget {
  /// Index of the selected tab; clamped into the items range.
  final int currentIndex;

  /// Called with the tapped tab's index.
  final ValueChanged<int> onItemSelected;

  /// The tabs, 2-5 entries.
  final List<SbExpandingBottomBarItem> items;

  /// Bar fill color; defaults to the theme's surface.
  final Color? backgroundColor;

  const SbExpandingBottomBar({
    super.key,
    required this.currentIndex,
    required this.onItemSelected,
    required this.items,
    this.backgroundColor,
  }) : assert(items.length >= 2 && items.length <= 5);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (items.isEmpty) return const SizedBox.shrink();
    final bg = backgroundColor ?? colorScheme.surface;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final selectedIndex = currentIndex.clamp(0, items.length - 1);
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration motionDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 300);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: SBSpacing.sm,
        bottom: bottomPadding > 0 ? bottomPadding : SBSpacing.md,
        left: SBSpacing.md,
        right: SBSpacing.md,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isSelected = index == selectedIndex;

          return Semantics(
            button: true,
            selected: isSelected,
            label: item.label,
            onTap: () => onItemSelected(index),
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onItemSelected(index),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: motionDuration,
                curve: Curves.easeOutQuint,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? item.activeColor.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(SBRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item.icon,
                      color: isSelected
                          ? item.activeColor
                          : colorScheme.onSurfaceVariant,
                      size: 24,
                    ),
                    AnimatedSize(
                      duration: motionDuration,
                      curve: Curves.easeOutQuint,
                      child: SizedBox(
                        width: isSelected ? null : 0,
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: isSelected ? 8.0 : 0.0,
                          ),
                          child: Text(
                            item.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: item.activeColor,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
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
