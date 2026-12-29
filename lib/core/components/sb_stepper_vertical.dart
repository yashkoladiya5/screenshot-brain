import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A vertical stepper: a column of numbered circles joined by connector
/// lines, with the step label beside each node. Steps before [currentStep]
/// are completed (filled node with a check), the step at [currentStep] is
/// current, and the rest are upcoming.
///
/// When [onStepTapped] is provided every node becomes a tappable button
/// announced as selected/current; otherwise the stepper is display-only.
/// Each node is announced as "Step N of M: label". The list is
/// non-scrollable and shrinks to its content, and [currentStep] is clamped
/// into `0..steps.length - 1` at build time (an empty list renders nothing).
class SbStepperVertical extends StatelessWidget {
  /// The step labels, top to bottom.
  final List<String> steps;

  /// The index of the current step.
  final int currentStep;

  /// Called with the tapped step's index when a node is tapped; null makes
  /// the stepper display-only.
  final ValueChanged<int>? onStepTapped;

  const SbStepperVertical({
    super.key,
    required this.steps,
    required this.currentStep,
    this.onStepTapped,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Release builds skip the constructor asserts; an out-of-range step used
    // to leave every node in the "upcoming" style.
    final int activeStep = steps.isEmpty
        ? 0
        : currentStep.clamp(0, steps.length - 1);

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: steps.length,
      itemBuilder: (context, index) {
        final isCompleted = index < activeStep;
        final isActive = index == activeStep;
        final isLast = index == steps.length - 1;

        final color = isCompleted || isActive
            ? colorScheme.primary
            : colorScheme.surfaceContainerHighest;
        final textColor = isActive
            ? colorScheme.onSurface
            : colorScheme.onSurfaceVariant;
        final fontWeight = isActive ? FontWeight.w600 : FontWeight.w500;

        return Semantics(
          button: onStepTapped != null,
          selected: isActive,
          label: 'Step ${index + 1} of ${steps.length}: ${steps[index]}',
          onTap: onStepTapped == null ? null : () => onStepTapped!(index),
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  GestureDetector(
                    onTap: onStepTapped != null
                        ? () => onStepTapped!(index)
                        : null,
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 300),
                      width: 28,
                      height: 28,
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
                              size: 16,
                              color: colorScheme.onPrimary,
                            )
                          : Text(
                              '${index + 1}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isActive
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 32, // Line height between steps
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: isCompleted
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest,
                    ),
                ],
              ),
              const SizedBox(width: SBSpacing.md),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    steps[index],
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: textColor,
                      fontWeight: fontWeight,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
