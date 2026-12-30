import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A selectable card: tapping it toggles [value] through [onChanged], and
/// the selected state paints a primary-tinted background, a 2 px primary
/// border and a filled check box, all cross-fading over 200 ms (instantly
/// under reduced motion).
///
/// [title] and optional [subtitle] render as bold body text, [icon] (when
/// given) tints with the selection, and [enabled] false dims the card to 60%
/// and ignores taps. Screen readers hear it as a checked/unchecked button
/// labelled [semanticLabel] — the visible text is read instead when omitted.
class SbCheckboxCard extends StatelessWidget {
  /// Whether the card is selected.
  final bool value;

  /// Called with the inverted state when the card is tapped.
  final ValueChanged<bool?> onChanged;

  /// Bold headline of the card.
  final Widget title;

  /// Optional supporting copy under [title].
  final Widget? subtitle;

  /// Optional leading icon tinted by the selection state.
  final Widget? icon;

  /// Optional screen-reader label; child text is read when omitted.
  final String? semanticLabel;

  /// Disables the card.
  final bool enabled;

  const SbCheckboxCard({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.icon,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final activeColor = colorScheme.primary;
    final borderColor = value
        ? activeColor
        : colorScheme.outlineVariant.withValues(alpha: 0.5);
    final backgroundColor = value
        ? activeColor.withValues(alpha: 0.08)
        : colorScheme.surface;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration motionDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Semantics(
      button: true,
      checked: value,
      enabled: enabled,
      label: semanticLabel,
      onTap: enabled ? () => onChanged(!value) : null,
      // A custom label replaces the visible title/subtitle; without this the
      // screen reader announced both the label and the duplicated text.
      excludeSemantics: semanticLabel != null,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: AnimatedContainer(
          duration: motionDuration,
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(SBRadius.lg),
            border: Border.all(color: borderColor, width: value ? 2.0 : 1.0),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? () => onChanged(!value) : null,
              borderRadius: BorderRadius.circular(SBRadius.lg),
              child: Padding(
                padding: const EdgeInsets.all(SBSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (icon != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(
                          right: SBSpacing.md,
                          top: 2,
                        ),
                        child: IconTheme(
                          data: IconThemeData(
                            color: value
                                ? activeColor
                                : colorScheme.onSurfaceVariant,
                            size: 24,
                          ),
                          child: icon!,
                        ),
                      ),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DefaultTextStyle(
                            style:
                                theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ) ??
                                TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                            child: title,
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 4),
                            DefaultTextStyle(
                              style:
                                  theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ) ??
                                  TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                              child: subtitle!,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: SBSpacing.sm),
                    AnimatedContainer(
                      duration: motionDuration,
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: value ? activeColor : Colors.transparent,
                        borderRadius: BorderRadius.circular(SBRadius.sm),
                        border: Border.all(
                          color: value ? activeColor : colorScheme.outline,
                          width: 2.0,
                        ),
                      ),
                      child: value
                          ? Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: colorScheme.onPrimary,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
