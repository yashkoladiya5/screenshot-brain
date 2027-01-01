import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A selectable radio card: tapping it selects [value] through [onChanged],
/// and the selected state paints a primary (or error, when [isDestructive])
/// 2 px border and an 8%-tinted fill while the ring thickens to 6 px — all
/// cross-fading over [SBAnimations.fast] (instantly under reduced motion).
///
/// [title] and optional [subtitle] render as bold/supporting text, and an
/// optional [icon] tints by selection. [enabled] false dims the card to 60%
/// and ignores taps. Announced to screen readers as a mutually-exclusive
/// radio with its checked and enabled state; [semanticLabel] replaces the
/// child's text when given.
class SbRadioCard<T> extends StatelessWidget {
  /// The value this card represents.
  final T value;

  /// The currently selected value of the group.
  final T groupValue;

  /// Called with [value] when the card is tapped.
  final ValueChanged<T?> onChanged;

  /// Bold headline of the card; rendered in bold title-medium.
  final Widget title;

  /// Optional supporting widget under the title.
  final Widget? subtitle;

  /// Optional leading icon tinted by the selection state.
  final Widget? icon;

  /// Paints the selected state in the error palette for destructive
  /// choices.
  final bool isDestructive;

  /// Optional screen-reader label; child text is read when omitted.
  final String? semanticLabel;

  /// Disables the card.
  final bool enabled;

  const SbRadioCard({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.icon,
    this.isDestructive = false,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final activeColor = isDestructive ? colorScheme.error : colorScheme.primary;
    final borderColor = isSelected
        ? activeColor
        : colorScheme.outlineVariant.withValues(alpha: 0.5);
    final backgroundColor = isSelected
        ? activeColor.withValues(alpha: 0.08)
        : colorScheme.surface;
    final duration = SBAnimations.respectReducedMotion(
      context,
      SBAnimations.fast,
    );

    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      enabled: enabled,
      label: semanticLabel,
      onTap: enabled ? () => onChanged(value) : null,
      excludeSemantics: semanticLabel != null,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(SBRadius.lg),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 2.0 : 1.0,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? () => onChanged(value) : null,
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
                            color: isSelected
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
                      duration: duration,
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? activeColor : colorScheme.outline,
                          width: isSelected ? 6.0 : 2.0,
                        ),
                      ),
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
