import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A small rounded pill showing [label], optionally with a leading [icon].
///
/// By default the pill is a solid [color] fill (default primary) with ink
/// resolved for contrast against it; [soft] instead paints a 14% tint of
/// [color] with [color] as the text/icon tone. The label is clamped to one
/// line with an ellipsis and its text scale to 1.2 so it fits the pill.
/// Screen readers hear [label] (or [semanticLabel] when given).
class SbBadge extends StatelessWidget {
  /// The badge text, clamped to one line.
  final String label;

  /// Accent color; solid fill by default, text/icon tone when [soft].
  /// Defaults to the theme's primary.
  final Color? color;

  /// Overrides the resolved text/icon color.
  final Color? textColor;

  /// Optional leading glyph, e.g. a status icon next to "Processed".
  final IconData? icon;

  /// Renders a soft tinted pill instead of a solid fill: [color] becomes the
  /// text/icon tone and its 14% tint the background. Reads calmer for status
  /// labels that repeat down a list.
  final bool soft;

  /// Optional screen-reader label when [label] is abbreviated.
  final String? semanticLabel;

  const SbBadge({
    super.key,
    required this.label,
    this.color,
    this.textColor,
    this.icon,
    this.soft = false,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final accent = color ?? colorScheme.primary;
    final background = soft ? accent.withValues(alpha: 0.14) : accent;
    // Resolve solid-fill ink from the actual fill: `onPrimary` is dark in the
    // dark theme (the brand cyan is bright) and would be unreadable on a
    // caller-supplied dark success/error badge.
    final solidInk = background.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;
    final foreground = textColor ?? (soft ? accent : solidInk);

    return Semantics(
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: SBSpacing.sm,
          vertical: SBSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(SBRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: foreground),
              const SizedBox(width: SBSpacing.xxs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.bold,
                ),
                // Badges sit inside fixed-height pills; an unclamped scale
                // factor made the label taller than the pill itself.
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
