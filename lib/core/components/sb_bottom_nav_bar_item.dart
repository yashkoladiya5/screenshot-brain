import 'package:flutter/material.dart';

class SbBottomNavBarItem {
  final String label;
  final IconData icon;
  final IconData? activeIcon;
  final int? badgeCount;

  const SbBottomNavBarItem({
    required this.label,
    required this.icon,
    this.activeIcon,
    this.badgeCount,
  });

  /// Converts this custom item definition into a standard Flutter NavigationDestination
  NavigationDestination toNavigationDestination(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Widget iconWidget = Icon(icon, color: colorScheme.onSurfaceVariant);
    Widget activeIconWidget = Icon(activeIcon ?? icon, color: colorScheme.onSecondaryContainer);

    final count = badgeCount;
    final hasBadge = count != null && count > 0;
    final badgeText = count != null && count > 99 ? '99+' : count?.toString();

    if (hasBadge) {
      iconWidget = Badge(
        label: Text(badgeText!),
        backgroundColor: colorScheme.error,
        textColor: colorScheme.onError,
        child: iconWidget,
      );

      activeIconWidget = Badge(
        label: Text(badgeText),
        backgroundColor: colorScheme.error,
        textColor: colorScheme.onError,
        child: activeIconWidget,
      );
    }

    // A visible badge is purely visual: screen readers only learn the count
    // through the destination's spoken label/tooltip. The spoken count must
    // match the visible badge, so anything past the 99+ cap is announced as
    // "99+ unread" instead of the raw number.
    final tooltip = hasBadge
        ? '$label, ${count > 99 ? '99+' : count} unread'
        : label;

    return NavigationDestination(
      icon: iconWidget,
      selectedIcon: activeIconWidget,
      label: label,
      tooltip: tooltip,
    );
  }
}
