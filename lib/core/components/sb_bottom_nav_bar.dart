import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbBottomNavBarItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  /// Optional unread count rendered as a small badge over the icon.
  final int? badgeCount;

  const SbBottomNavBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount,
  });
}

class SbBottomNavBar extends StatelessWidget {
  final List<SbBottomNavBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const SbBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final duration = SBAnimations.respectReducedMotion(
      context,
      SBAnimations.fast,
    );
    // A stale index after the tab list shrinks leaves every tab unselected
    // and breaks the selected semantics; clamp like SbBottomNav does.
    final maxIndex = items.isEmpty ? 0 : items.length - 1;
    final safeIndex = currentIndex.clamp(0, maxIndex);

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SBSpacing.sm,
            vertical: SBSpacing.sm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = index == safeIndex;
              // The badge is inside the excluded subtree, so its count has to
              // join the label or screen readers never hear it.
              final badge = item.badgeCount;
              final label = badge != null && badge > 0
                  ? '${item.label}, $badge unread'
                  : item.label;

              return Semantics(
                selected: isSelected,
                button: true,
                label: label,
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => onTap(index),
                  borderRadius: BorderRadius.circular(SBRadius.full),
                  child: AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeInOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: SBSpacing.lg,
                      vertical: SBSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primaryContainer.withValues(alpha: 0.5)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(SBRadius.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _maybeBadge(
                          colorScheme,
                          item.badgeCount,
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: SBSpacing.xs),
                          Text(
                            item.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _maybeBadge(ColorScheme colorScheme, int? count, Widget child) {
    if (count == null || count <= 0) return child;
    return Badge(
      label: Text(count > 99 ? '99+' : '$count'),
      backgroundColor: colorScheme.error,
      textColor: colorScheme.onError,
      child: child,
    );
  }
}
