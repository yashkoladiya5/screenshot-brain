import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A list row pairing a 24 px checkbox with a [title], optional
/// [subtitle] and optional [trailing] widget: tapping the row toggles the
/// box through [onChanged].
///
/// [isDense] tightens the row padding; [enabled] false dims the row to 50%
/// and ignores taps. Title and subtitle clamp to two lines with ellipsis and
/// their text scale is capped (1.3 / 1.2). The row is announced to screen
/// readers as one checked/unchecked toggle labelled "title. subtitle" (or
/// just the title).
class SbCheckboxListItem extends StatelessWidget {
  /// Row headline, clamped to two lines.
  final String title;

  /// Optional supporting copy under [title], clamped to two lines; blank
  /// values are treated as absent.
  final String? subtitle;

  /// Whether the checkbox is checked.
  final bool value;

  /// Called with the new state when the row or box is toggled.
  final ValueChanged<bool?> onChanged;

  /// Uses tighter vertical padding; defaults to false.
  final bool isDense;

  /// Optional trailing widget (badge, count) after the title block.
  final Widget? trailing;

  /// Disables the row and dims the control.
  final bool enabled;

  const SbCheckboxListItem({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.isDense = false,
    this.trailing,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final trimmedSubtitle = subtitle?.trim();
    final hasSubtitle = trimmedSubtitle != null && trimmedSubtitle.isNotEmpty;
    final control = GestureDetector(
      onTap: enabled ? () => onChanged(!value) : null,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: SBSpacing.md,
          vertical: isDense ? SBSpacing.sm : SBSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // The checkbox + label group used to be a shrink-wrapped Row
            // holding an Expanded label. A min-size Row gives its non-flex
            // children unbounded width, so that Expanded asserted during
            // layout. Expanding the group keeps the label bounded.
            Expanded(
              child: ExcludeSemantics(
              child: Row(
                children: [
                  SizedBox(
                    height: 24,
                    width: 24,
                    child: Checkbox(
                      value: value,
                      onChanged: enabled ? onChanged : null,
                      activeColor: colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      side: BorderSide(
                        color: colorScheme.outlineVariant,
                        width: 2,
                      ),
                    ),
                  ),
                  const SizedBox(width: SBSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.3),
                        ),
                        if (hasSubtitle) ...[
                          const SizedBox(height: SBSpacing.xxs),
                          Text(
                            trimmedSubtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 1.2),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: SBSpacing.sm),
              trailing!,
            ],
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      checked: value,
      enabled: enabled,
      label: hasSubtitle ? '${title.trim()}. $trimmedSubtitle' : title.trim(),
      onTap: enabled ? () => onChanged(!value) : null,
      excludeSemantics: true,
      child: Opacity(opacity: enabled ? 1 : 0.5, child: control),
    );
  }
}
