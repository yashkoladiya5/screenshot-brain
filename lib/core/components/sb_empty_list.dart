import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// An empty-list placeholder: an optional circular [icon] badge above a
/// [title], optional [message] and optional [action] widget, centered in
/// the available space.
///
/// [accentColor] tints the badge circle and icon (defaults to the muted
/// surface tone), and [compact] shrinks the badge and copy for an inline
/// empty section inside an otherwise populated screen. The copy is announced
/// to screen readers as a live region "title. message" while the action is
/// left reachable.
class SbEmptyList extends StatelessWidget {
  /// Headline explaining the empty state.
  final String title;

  /// Optional supporting copy under [title].
  final String? message;

  /// Optional icon shown in the circular badge above the copy.
  final IconData? icon;

  /// Optional widget (e.g. a button) shown below the copy.
  final Widget? action;

  /// Icon badge tint; defaults to the muted surface tone.
  final Color? accentColor;

  /// Shrinks the badge and copy for an inline empty section inside a
  /// populated screen.
  final bool compact;

  const SbEmptyList({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.action,
    this.accentColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final accent = accentColor ?? colorScheme.onSurfaceVariant;
    return Semantics(
      container: true,
      liveRegion: true,
      label: message == null ? title : '$title. $message',
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(compact ? SBSpacing.lg : SBSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // The parent Semantics label already carries the copy; exclude
              // the duplicated text/icon while leaving the action reachable.
              ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Container(
                        padding: EdgeInsets.all(
                          compact ? SBSpacing.md : SBSpacing.lg,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor == null
                              ? colorScheme.surfaceContainerHighest
                              : Color.alphaBlend(
                                  accent.withValues(alpha: 0.12),
                                  colorScheme.surface,
                                ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          size: compact ? 28 : 48,
                          color: accentColor == null
                              ? colorScheme.onSurfaceVariant
                              : accent,
                        ),
                      ),
                      SizedBox(height: compact ? SBSpacing.md : SBSpacing.lg),
                    ],
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style:
                            (compact
                                    ? theme.textTheme.titleSmall
                                    : theme.textTheme.titleMedium)
                                ?.copyWith(
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (message != null) ...[
                      const SizedBox(height: SBSpacing.xs),
                      Text(
                        message!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
              if (action != null) ...[
                SizedBox(height: compact ? SBSpacing.md : SBSpacing.lg),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
