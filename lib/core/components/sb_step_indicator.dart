import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A step indicator: [totalSteps] dots (asserted positive) where the current
/// one stretches to [activeWidth], completed dots stay in [activeColor] and
/// upcoming dots remain [dotSize] circles in [inactiveColor], morphing over
/// [SBAnimations.slow] (instantly under reduced motion).
///
/// [currentStep] is clamped into range so a stale persisted step never
/// overflows. With [onStepTapped] each dot gets a full 44 px touch target and
/// reports its index, turning the indicator into a stepper; without it the
/// dots are decorative. Gaps between dots are [spacing] on each side.
/// Announced to screen readers as [semanticLabel] (default "Step N of M").
class SbStepIndicator extends StatelessWidget {
  /// Total number of steps; must be greater than zero.
  final int totalSteps;

  /// Zero-based index of the current step; clamped into range.
  final int currentStep;

  /// Color of the active and completed dots; defaults to the theme's
  /// primary.
  final Color? activeColor;

  /// Color of upcoming dots; defaults to the surface container.
  final Color? inactiveColor;

  /// Accessibility label; defaults to `Step N of M`.
  final String? semanticLabel;

  /// Optional tap handler; when supplied each dot becomes a 44px touch
  /// target so the indicator can double as a stepper control.
  final ValueChanged<int>? onStepTapped;

  /// Width of the active pill and the diameter of the inactive dots.
  final double activeWidth;
  final double dotSize;

  /// Gap between dots.
  final double spacing;

  const SbStepIndicator({
    super.key,
    required this.totalSteps,
    required this.currentStep,
    this.activeColor,
    this.inactiveColor,
    this.semanticLabel,
    this.onStepTapped,
    this.activeWidth = 24.0,
    this.dotSize = 8.0,
    this.spacing = 4.0,
  }) : assert(totalSteps > 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? colorScheme.primary;
    final inactive = inactiveColor ?? colorScheme.surfaceContainerHighest;
    // A stale or negative index must not overflow the list generation; clamp
    // instead of asserting so a persisted/restored step can never crash the
    // screen in release mode.
    final step = currentStep.clamp(0, totalSteps - 1);
    final duration = SBAnimations.respectReducedMotion(
      context,
      SBAnimations.slow,
    );

    return Semantics(
      container: true,
      label: semanticLabel ?? 'Step ${step + 1} of $totalSteps',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < totalSteps; index++)
            _StepDot(
              index: index,
              isActive: index == step,
              isCompleted: index < step,
              active: active,
              inactive: inactive,
              duration: duration,
              activeWidth: activeWidth,
              dotSize: dotSize,
              spacing: spacing,
              onTap: onStepTapped,
            ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.index,
    required this.isActive,
    required this.isCompleted,
    required this.active,
    required this.inactive,
    required this.duration,
    required this.activeWidth,
    required this.dotSize,
    required this.spacing,
    required this.onTap,
  });

  final int index;
  final bool isActive;
  final bool isCompleted;
  final Color active;
  final Color inactive;
  final Duration duration;
  final double activeWidth;
  final double dotSize;
  final double spacing;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final dot = AnimatedContainer(
      duration: duration,
      curve: Curves.easeInOut,
      margin: EdgeInsets.symmetric(horizontal: spacing),
      height: dotSize,
      width: isActive ? activeWidth : dotSize,
      decoration: BoxDecoration(
        color: (isActive || isCompleted) ? active : inactive,
        borderRadius: BorderRadius.circular(SBRadius.full),
      ),
    );
    final onTap = this.onTap;
    if (onTap == null) return dot;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(index),
      child: SizedBox(
        height: SBSizes.minTouchTarget,
        child: Center(child: dot),
      ),
    );
  }
}
