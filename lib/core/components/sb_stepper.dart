import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A horizontal progress stepper: numbered circles joined by connector
/// lines, with optional labels under each circle. Steps before
/// [currentStep] are completed (check icon), the step at [currentStep] is
/// current, and the rest are upcoming.
///
/// The widget is announced to screen readers as a live region "Step N of
/// M". Inputs are clamped at build time (asserts disappear in release
/// builds): [totalSteps] below 1 is treated as a single step and
/// [currentStep] is clamped into `0..totalSteps`.
class SbStepper extends StatelessWidget {
  /// How many steps to render; must be positive.
  final int totalSteps;

  /// The index of the current step, `0..totalSteps`.
  final int currentStep;

  /// Optional labels rendered under each circle; entries beyond this
  /// list's length render no label.
  final List<String>? stepLabels;

  const SbStepper({
    super.key,
    required this.totalSteps,
    required this.currentStep,
    this.stepLabels,
  }) : assert(totalSteps > 0),
       assert(currentStep >= 0 && currentStep <= totalSteps);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final steps = totalSteps < 1 ? 1 : totalSteps;
    final step = currentStep.clamp(0, steps);

    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Step $step of $steps',
      child: Row(
        children: List.generate(steps * 2 - 1, (index) {
          final stepIndex = index ~/ 2;
          final isLine = index % 2 != 0;

          if (isLine) {
            final isCompleted = step > stepIndex;
            return Expanded(
              child: Container(
                height: 2,
                color: isCompleted
                    ? colorScheme.primary
                    : colorScheme.outlineVariant,
              ),
            );
          }

          final isCompleted = step > stepIndex;
          final isCurrent = step == stepIndex;

          final circleColor = isCompleted || isCurrent
              ? colorScheme.primary
              : colorScheme.surfaceContainerHighest;
          final textColor = isCompleted || isCurrent
              ? colorScheme.onPrimary
              : colorScheme.onSurfaceVariant;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: circleColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: isCompleted
                    ? Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: colorScheme.onPrimary,
                      )
                    : Text(
                        '${stepIndex + 1}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              if (stepLabels != null && stepIndex < stepLabels!.length) ...[
                const SizedBox(height: SBSpacing.xxs),
                Text(
                  stepLabels![stepIndex],
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isCurrent
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}
