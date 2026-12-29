import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A horizontal stepper: numbered circles joined by divider lines, with the
/// step label under each node. Steps before [currentStep] are completed
/// (filled node with a check), the step at [currentStep] is current, and
/// the rest are upcoming.
///
/// When [onStepTapped] is provided every node becomes a tappable button
/// announced as selected/current; otherwise the stepper is display-only.
/// Each node is announced as "Step N of M: label". An empty [steps] list
/// renders nothing, and [currentStep] is clamped into `0..steps.length - 1`
/// at build time.
class SbStepperHorizontal extends StatelessWidget {
  /// The step labels, left to right.
  final List<String> steps;

  /// The index of the current step.
  final int currentStep;

  /// Called with the tapped step's index when a node is tapped; null makes
  /// the stepper display-only.
  final ValueChanged<int>? onStepTapped;

  const SbStepperHorizontal({
    super.key,
    required this.steps,
    required this.currentStep,
    this.onStepTapped,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // An empty step list used to generate a negative item count and throw.
    if (steps.isEmpty) return const SizedBox.shrink();

    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final int activeStep = currentStep.clamp(0, steps.length - 1);

    return Row(
      children: List.generate(steps.length * 2 - 1, (index) {
        if (index.isOdd) {
          // Divider
          final stepIndex = index ~/ 2;
          final isCompleted = stepIndex < activeStep;
          return Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: SBSpacing.sm),
              color: isCompleted
                  ? colorScheme.primary
                  : colorScheme.surfaceContainerHighest,
            ),
          );
        } else {
          // Step circle
          final stepIndex = index ~/ 2;
          final isCompleted = stepIndex < activeStep;
          final isActive = stepIndex == activeStep;

          final color = isCompleted || isActive
              ? colorScheme.primary
              : colorScheme.surfaceContainerHighest;

          return Semantics(
            button: onStepTapped != null,
            selected: isActive,
            label:
                'Step ${stepIndex + 1} of ${steps.length}: ${steps[stepIndex]}',
            onTap: onStepTapped == null ? null : () => onStepTapped!(stepIndex),
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onStepTapped != null
                  ? () => onStepTapped!(stepIndex)
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 300),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? colorScheme.primary
                          : colorScheme.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: isCompleted
                        ? Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: colorScheme.onPrimary,
                          )
                        : Text(
                            '${stepIndex + 1}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: isActive
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                  const SizedBox(height: SBSpacing.xs),
                  Text(
                    steps[stepIndex],
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isActive
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      }),
    );
  }
}
