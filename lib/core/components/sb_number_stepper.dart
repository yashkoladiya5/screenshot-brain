import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A quantity stepper: a pill with minus/plus buttons around the current
/// [value], emitting [value ± step] through [onChanged] on each tap.
///
/// A reversed [min]/[max] range is normalized (swapped) and [value] is
/// clamped into it, so a corrupt range can never render dead buttons or an
/// unrenderable value; [step] below 1 is treated as 1. Each button is
/// disabled at the bound (or when [enabled] is false, which also dims the
/// value). The group is announced to screen readers with [semanticLabel]
/// (default "Quantity") and the value as its semantic value; buttons read
/// "Decrease"/"Increase".
class SbNumberStepper extends StatelessWidget {
  /// Current quantity, clamped into the min..max window for display.
  final int value;

  /// Called with the new clamped quantity on each tap.
  final ValueChanged<int> onChanged;

  /// Lower bound of the range; defaults to 0.
  final int min;

  /// Upper bound of the range; defaults to 100.
  final int max;

  /// Amount added or removed per tap; clamped into the min..max window.
  final int step;

  /// Disables both buttons without removing the stepper from the layout.
  final bool enabled;

  /// Accessibility label for the group; the value is announced separately.
  final String? semanticLabel;

  const SbNumberStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.enabled = true,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // A reversed or corrupt range must not make the value unrenderable or
    // the buttons permanently dead; normalize the bounds first.
    final lower = min <= max ? min : max;
    final upper = min <= max ? max : min;
    final safeValue = value.clamp(lower, upper);
    final safeStep = step < 1 ? 1 : step;
    final atMin = !enabled || safeValue <= lower;
    final atMax = !enabled || safeValue >= upper;

    void emit(int next) => onChanged(next.clamp(lower, upper));

    return Semantics(
      container: true,
      label: semanticLabel ?? 'Quantity',
      value: '$safeValue',
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(SBRadius.full),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepperButton(
              icon: Icons.remove_rounded,
              label: 'Decrease',
              onPressed: atMin ? null : () => emit(safeValue - safeStep),
              colorScheme: colorScheme,
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: SBSpacing.sm),
              constraints: const BoxConstraints(minWidth: 40),
              alignment: Alignment.center,
              child: Text(
                '$safeValue',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: enabled
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
            _StepperButton(
              icon: Icons.add_rounded,
              label: 'Increase',
              onPressed: atMax ? null : () => emit(safeValue + safeStep),
              colorScheme: colorScheme,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final ColorScheme colorScheme;

  const _StepperButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(SBRadius.full),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: SBSizes.minTouchTarget,
              minHeight: SBSizes.minTouchTarget,
            ),
            child: Center(
              child: Icon(
                icon,
                size: 20,
                color: onPressed == null
                    ? colorScheme.onSurfaceVariant.withValues(alpha: 0.3)
                    : colorScheme.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
