import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A horizontal step timeline: evenly spaced numbered nodes joined by
/// connector lines, with labels underneath. Steps before [currentStep] are
/// completed (filled node with a check), the step at [currentStep] is
/// current (ringed node), and the rest are upcoming.
///
/// Each column is announced to screen readers as
/// "label, step N of M, completed/current/upcoming" and labels clamp their
/// text scale factor so large system fonts cannot overflow.
class SbTimelineHorizontal extends StatelessWidget {
  /// The step labels, left to right; must not be empty.
  final List<String> steps;

  /// The index of the current step; `0` means the first step is current and
  /// `steps.length` means all steps are completed.
  final int currentStep;

  /// Node and connector color for completed and current steps; defaults to
  /// `colorScheme.primary`.
  final Color? activeColor;

  /// Node and connector color for upcoming steps; defaults to
  /// `colorScheme.surfaceContainerHighest`.
  final Color? inactiveColor;

  const SbTimelineHorizontal({
    super.key,
    required this.steps,
    required this.currentStep,
    this.activeColor,
    this.inactiveColor,
  }) : assert(steps.length > 0),
       assert(currentStep >= 0 && currentStep <= steps.length);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? colorScheme.primary;
    final inactive = inactiveColor ?? colorScheme.surfaceContainerHighest;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(steps.length, (index) {
        final isCompleted = index < currentStep;
        final isActive = index == currentStep;
        final isLast = index == steps.length - 1;

        final label = steps[index];
        return Expanded(
          child: Semantics(
            label:
                '$label, step ${index + 1} of ${steps.length}, '
                '${isCompleted
                    ? 'completed'
                    : isActive
                    ? 'current'
                    : 'upcoming'}',
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    // Left connector (hidden for first item)
                    Expanded(
                      child: Container(
                        height: 2,
                        color: index == 0
                            ? Colors.transparent
                            : (isCompleted || isActive ? active : inactive),
                      ),
                    ),
                    // Node
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isCompleted || isActive ? active : inactive,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isActive
                              ? active.withValues(alpha: 0.3)
                              : Colors.transparent,
                          width: isActive ? 4 : 0,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: isCompleted
                          ? Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: colorScheme.onPrimary,
                            )
                          : Text(
                              '${index + 1}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isActive
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                    // Right connector (hidden for last item)
                    Expanded(
                      child: Container(
                        height: 2,
                        color: isLast
                            ? Colors.transparent
                            : (isCompleted ? active : inactive),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SBSpacing.sm),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.2),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    color: isActive || isCompleted
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
