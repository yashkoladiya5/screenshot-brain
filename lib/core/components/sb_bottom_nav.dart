import 'package:flutter/material.dart';

/// A Material [NavigationBar] wrapper for app navigation: [items] become
/// destinations, the selected one is highlighted, and tapping calls [onTap]
/// with the destination index.
///
/// [currentIndex] is clamped into range so a stale index after the list
/// shrinks cannot assert, and fewer than two items renders nothing (the
/// underlying bar requires at least two destinations). Colors default to the
/// theme's surface and primary container; [height] and [elevation] overrides
/// are ignored when non-finite or negative. The whole bar can be labelled
/// for screen readers with [semanticsLabel].
class SbBottomNav extends StatelessWidget {
  /// Index of the selected destination; clamped into the items range.
  final int currentIndex;

  /// Called with the tapped destination's index.
  final ValueChanged<int> onTap;

  /// The navigation destinations; at least two are required to render.
  final List<BottomNavigationBarItem> items;

  /// Whether destination labels are always shown, never, or only for the
  /// selected item. Defaults to Material's adaptive behaviour.
  final NavigationDestinationLabelBehavior labelBehavior;

  /// Bar height; null uses the Material default (80).
  final double? height;

  /// Optional elevation override; the theme keeps the bar flat by default.
  final double? elevation;

  /// Optional surface and indicator overrides for use over media.
  final Color? backgroundColor;
  final Color? indicatorColor;

  /// Accessibility label for the whole bar, e.g. "Primary navigation".
  final String? semanticsLabel;

  const SbBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.labelBehavior = NavigationDestinationLabelBehavior.alwaysShow,
    this.height,
    this.elevation,
    this.backgroundColor,
    this.indicatorColor,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // NavigationBar asserts at least two destinations; a transient empty or
    // single-item list (e.g. while permissions gate tabs) must render
    // nothing instead of crashing the whole scaffold.
    if (items.length < 2) return const SizedBox.shrink();
    // A stale index after the destination list shrinks would assert inside
    // NavigationBar; clamp it to the available range instead.
    final maxIndex = items.length - 1;
    final safeIndex = currentIndex.clamp(0, maxIndex);
    final safeHeight = height != null && height!.isFinite && height! >= 0
        ? height
        : null;
    final safeElevation =
        elevation != null && elevation!.isFinite && elevation! >= 0
        ? elevation
        : null;

    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Semantics(
        container: true,
        label: semanticsLabel,
        child: NavigationBar(
          selectedIndex: safeIndex,
          onDestinationSelected: items.isEmpty ? null : onTap,
          height: safeHeight,
          elevation: safeElevation,
          labelBehavior: labelBehavior,
          backgroundColor: backgroundColor ?? colorScheme.surface,
          indicatorColor: indicatorColor ?? colorScheme.primaryContainer,
          destinations: [
            for (final item in items)
              NavigationDestination(
                icon: item.icon,
                selectedIcon: item.activeIcon,
                label: item.label ?? '',
                tooltip: item.label,
              ),
          ],
        ),
      ),
    );
  }
}
