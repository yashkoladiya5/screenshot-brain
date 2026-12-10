import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbToggleButton extends StatelessWidget {
  final bool isSelected;
  final ValueChanged<bool> onToggle;
  final Widget child;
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
