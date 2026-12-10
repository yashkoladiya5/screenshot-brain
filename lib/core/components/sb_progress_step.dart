import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbProgressStep extends StatelessWidget {
  final int totalSteps;
  final int currentStep;
  final double height;
  final Color? activeColor;
  final Color? inactiveColor;

  /// Accessibility label; defaults to `Step N of M`.
  final String? semanticLabel;

  const SbProgressStep({
    super.key,
    required this.totalSteps,
    required this.currentStep,
    this.height = 6.0,
    this.activeColor,
    this.inactiveColor,
    this.semanticLabel,
  }) : assert(totalSteps > 0),
       assert(currentStep >= 0 && currentStep <= totalSteps);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? colorScheme.primary;
    final inactive = inactiveColor ?? colorScheme.surfaceContainerHighest;
    final steps = totalSteps < 1 ? 1 : totalSteps;
    final step = currentStep.clamp(0, steps);
    final barHeight = height < 0 ? 0.0 : height;
    final duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : const Duration(milliseconds: 300);

    return Semantics(
      container: true,
      liveRegion: true,
      label: semanticLabel ?? 'Step $step of $steps',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final spacing = SBSpacing.xs;
          // Total width minus all the spacing gaps, divided by number of steps
          final stepWidth = math.max(
            0.0,
            (constraints.maxWidth - (spacing * (steps - 1))) / steps,
          );

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(steps, (index) {
              final isCompleted = index < step;

              return AnimatedContainer(
                duration: duration,
                curve: Curves.easeInOut,
                height: barHeight,
                width: stepWidth,
                decoration: BoxDecoration(
                  color: isCompleted ? active : inactive,
                  borderRadius: BorderRadius.circular(SBRadius.full),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
