import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A toggle chip: tapping flips [isSelected] through [onToggle], and the
/// selected state fills with the primary container, thickens the border to
/// 2 px primary and turns the label bold — all cross-fading over
/// [SBAnimations.fast] (instant under reduced motion) with an ease-in-out
/// curve.
///
/// Unselected it stays transparent with a 1 px outline-variant border and
/// on-surface text. [padding] defaults to md horizontal, sm vertical, and the
/// child's text/icon colors are provided by the inherited styles unless it
/// sets its own. [enabled] false dims the button to 50% and ignores taps.
/// Announced as a button with its selected and enabled states and
/// [semanticLabel] (the child's text is read when omitted).
class SbToggleButton extends StatelessWidget {
  /// Whether the chip is selected.
  final bool isSelected;

  /// Called with the inverted state when the chip is tapped.
  final ValueChanged<bool> onToggle;

  /// The label or content shown inside the chip.
  final Widget child;

  /// Inner padding of the chip; defaults to md horizontal, sm vertical.
  final EdgeInsetsGeometry padding;

  /// Accessibility label; the child text is used when omitted.
  final String? semanticLabel;

  /// Disables taps and dims the button.
  final bool enabled;

  const SbToggleButton({
    super.key,
    required this.isSelected,
    required this.onToggle,
    required this.child,
    this.padding = const EdgeInsets.symmetric(
      horizontal: SBSpacing.md,
      vertical: SBSpacing.sm,
    ),
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final duration = SBAnimations.respectReducedMotion(
      context,
      SBAnimations.fast,
    );
    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      label: semanticLabel,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? () => onToggle(!isSelected) : null,
            borderRadius: BorderRadius.circular(SBRadius.md),
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeInOut,
              padding: padding,
              decoration: BoxDecoration(
                color: isSelected
                    ? colorScheme.primaryContainer
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(SBRadius.md),
                border: Border.all(
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                  width: isSelected ? 2.0 : 1.0,
                ),
              ),
              child: DefaultTextStyle(
                style:
                    theme.textTheme.labelLarge?.copyWith(
                      color: isSelected
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ) ??
                    TextStyle(
                      color: isSelected
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                    ),
                child: IconTheme(
                  data: IconThemeData(
                    color: isSelected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
