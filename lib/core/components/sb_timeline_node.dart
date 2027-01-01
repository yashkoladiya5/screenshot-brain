import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A single vertical timeline row: a 32 px indicator column with a 2 px
/// connecting line above (omitted when [isFirst]) and below (omitted when
/// [isLast]), and a 16 px node that fills primary with a check icon when
/// [isCompleted] or renders as an outlined surface circle otherwise.
///
/// The content column shows [title] in bold title-small (on-surface when
/// completed, on-surface-variant otherwise via the inherited text style),
/// an optional muted [subtitle], and an optional [child] widget beneath.
/// The row stretches to the tallest sibling via [IntrinsicHeight], and lines
/// run in primary when completed and the surface container otherwise. The
/// row has no semantics wrapper — the caller supplies the content's own.
class SbTimelineNode extends StatelessWidget {
  /// Whether this is the first row (hides the line above).
  final bool isFirst;

  /// Whether this is the last row (hides the line below).
  final bool isLast;

  /// Whether the node is completed (filled primary with a check).
  final bool isCompleted;

  /// The row headline.
  final Widget title;

  /// Optional supporting line under the title.
  final Widget? subtitle;

  /// Optional extra content below the subtitle.
  final Widget? child;

  const SbTimelineNode({
    super.key,
    this.isFirst = false,
    this.isLast = false,
    this.isCompleted = false,
    required this.title,
    this.subtitle,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    final nodeColor = isCompleted ? colorScheme.primary : colorScheme.outlineVariant;
    final lineColor = isCompleted ? colorScheme.primary : colorScheme.surfaceContainerHighest;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline Indicator Column
          SizedBox(
            width: 32,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                // Connecting line above the node (omitted for the first
                // entry — `isFirst` was previously accepted and ignored, so
                // a mid-list node never connected to the one above it).
                if (!isFirst)
                  Positioned(
                    top: 0,
                    height: 8,
                    child: Container(
                      width: 2,
                      color: lineColor,
                    ),
                  ),
                // Connecting line below the node
                if (!isLast)
                  Positioned(
                    top: 24, // Start below the node
                    bottom: 0,
                    child: Container(
                      width: 2,
                      color: lineColor,
                    ),
                  ),
                // The Node itself
                Positioned(
                  top: 8,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: isCompleted ? nodeColor : colorScheme.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: nodeColor,
                        width: 2,
                      ),
                    ),
                    child: isCompleted
                        ? Icon(Icons.check_rounded, size: 10, color: colorScheme.onPrimary)
                        : null,
                  ),
                ),
              ],
            ),
          ),
          
          // Content Column
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: SBSpacing.sm, bottom: SBSpacing.lg, top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DefaultTextStyle(
                    style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
                      fontWeight: FontWeight.bold,
                      color: isCompleted ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
                    ),
                    child: title,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    DefaultTextStyle(
                      style: (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                      ),
                      child: subtitle!,
                    ),
                  ],
                  if (child != null) ...[
                    const SizedBox(height: SBSpacing.sm),
                    child!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
