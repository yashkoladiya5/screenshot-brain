import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbBadgeOverlay extends StatelessWidget {
  final Widget child;
  final String? label;
  final bool showBadge;
  final Color? badgeColor;
  final Color? textColor;
  final Offset offset;

  /// Accessibility announcement for the badge, e.g. "3 unread". Screen
  /// readers otherwise read only the child and miss the overlay entirely.
  final String? semanticLabel;

  const SbBadgeOverlay({
    super.key,
    required this.child,
    this.label,
    this.showBadge = true,
    this.badgeColor,
    this.textColor,
    this.offset = const Offset(4, -4),
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (!showBadge) return child;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bColor = badgeColor ?? colorScheme.error;
    final tColor = textColor ?? colorScheme.onError;
    final hasLabel = label != null && label!.trim().isNotEmpty;

    return Semantics(
      container: true,
      liveRegion: true,
      label: semanticLabel ?? label,
      // A caller-supplied announcement already describes the badge; keeping
      // the child's semantics too would read the state twice.
      excludeSemantics: semanticLabel != null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          Positioned(
            top: offset.dy,
            right: offset.dx,
            // The badge text is already represented by the parent Semantics
            // label; excluding it keeps the announcement from repeating the
            // count while leaving the child's own semantics intact.
            child: ExcludeSemantics(
              child: Container(
                padding: EdgeInsets.all(hasLabel ? 2.0 : 4.0).copyWith(
                  left: hasLabel ? 6.0 : 4.0,
                  right: hasLabel ? 6.0 : 4.0,
                ),
                decoration: BoxDecoration(
                  color: bColor,
                  shape: hasLabel ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: hasLabel
                      ? BorderRadius.circular(SBRadius.full)
                      : null,
                  border: Border.all(color: colorScheme.surface, width: 1.5),
                ),
                constraints: const BoxConstraints(minWidth: 10, minHeight: 10),
                child: hasLabel
                    ? Text(
                        label!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          height: 1,
                        ),
                        textAlign: TextAlign.center,
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
