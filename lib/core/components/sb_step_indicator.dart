import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbStepIndicator extends StatelessWidget {
  final int totalSteps;
  final int currentStep;
  final Color? activeColor;
  final Color? inactiveColor;

  /// Accessibility label; defaults to `Step N of M`.
  final String? semanticLabel;

  const SbStepIndicator({
    super.key,
    required this.totalSteps,
    required this.currentStep,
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

    return Semantics(
      label: semanticLabel ?? 'Step $currentStep of $totalSteps',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(totalSteps, (index) {
          final isActive = index == currentStep;
          final isCompleted = index < currentStep;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            margin: const EdgeInsets.symmetric(horizontal: 4.0),
            height: 8.0,
            width: isActive ? 24.0 : 8.0,
            decoration: BoxDecoration(
              color: (isActive || isCompleted) ? active : inactive,
              borderRadius: BorderRadius.circular(SBRadius.full),
            ),
          );
        }),
      ),
    );
  }
}
