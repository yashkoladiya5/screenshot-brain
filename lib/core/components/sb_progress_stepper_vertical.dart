import 'package:flutter/material.dart';
import '../design/tokens.dart';
import '../theme/theme_extensions.dart';

/// One row of a [SbProgressStepperVertical]: a node, a title, an optional
/// subtitle, and optional expanded content shown only while the step is
/// [isActive].
class SbProgressStep {
  /// The step's headline; limited to two lines with an ellipsis overflow.
  final String title;

  /// Optional secondary line rendered under the title in a muted color.
  final String? subtitle;

  /// Optional body shown below the title, but only when [isActive] is true.
  final Widget? content;

  /// Whether this is the step the user is on; paints the node as a hollow
  /// ring in [SbProgressStepperVertical.activeColor] and boldens the title.
  final bool isActive;

  /// Whether this step is done; paints a filled node with a check icon and
  /// colors the connector line below it with the completed color.
  final bool isCompleted;

  const SbProgressStep({
    required this.title,
    this.subtitle,
    this.content,
    this.isActive = false,
    this.isCompleted = false,
  });
}

/// A vertical progress stepper: a column of [SbProgressStep] rows joined by
/// connector lines, each row announced to screen readers as
/// "Step N of M, title, completed/current/upcoming".
///
/// The list is non-scrollable ([NeverScrollableScrollPhysics]) and shrinks
/// to its content, so it is meant to be embedded in an already scrollable
/// parent or a fixed-height layout.
class SbProgressStepperVertical extends StatelessWidget {
  /// The rows to render, top to bottom.
  final List<SbProgressStep> steps;

  /// Node and title color for the active step; defaults to
  /// `colorScheme.primary`.
  final Color? activeColor;

  /// Node and connector color for completed steps; defaults to
  /// `context.sbSuccess`.
  final Color? completedColor;

  /// Node and connector color for upcoming steps; defaults to
  /// `colorScheme.surfaceContainerHighest`.
  final Color? inactiveColor;

  const SbProgressStepperVertical({
    super.key,
    required this.steps,
    this.activeColor,
    this.completedColor,
    this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? colorScheme.primary;
    final completed = completedColor ?? context.sbSuccess;
    final inactive = inactiveColor ?? colorScheme.surfaceContainerHighest;

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: steps.length,
      itemBuilder: (context, index) {
        final step = steps[index];
        final isLast = index == steps.length - 1;

        Color nodeColor = inactive;
        if (step.isCompleted) {
          nodeColor = completed;
        } else if (step.isActive) {
          nodeColor = active;
        }

        final state = step.isCompleted
            ? 'completed'
            : step.isActive
            ? 'current'
            : 'upcoming';
        return Semantics(
          container: true,
          label:
              'Step ${index + 1} of ${steps.length}, ${step.title}, $state'
              '${step.subtitle == null ? '' : '. ${step.subtitle}'}',
          excludeSemantics: true,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Column 1: Node and Line
                Column(
                  children: [
                    // Node
                    Container(
                      width: 24,
                      height: 24,
                      margin: const EdgeInsets.only(top: 2), // Align with text
                      decoration: BoxDecoration(
                        color: step.isActive ? colorScheme.surface : nodeColor,
                        shape: BoxShape.circle,
                        border: step.isActive
                            ? Border.all(color: active, width: 3)
                            : null,
                      ),
                      child: step.isCompleted
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 14,
                            )
                          : null,
                    ),
                    // Connecting Line
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: step.isCompleted ? completed : inactive,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: SBSpacing.md),

                // Column 2: Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: SBSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: step.isActive || step.isCompleted
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: step.isActive
                                ? active
                                : (step.isCompleted
                                      ? colorScheme.onSurface
                                      : colorScheme.onSurfaceVariant),
                          ),
                        ),
                        if (step.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            step.subtitle!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (step.content != null && step.isActive) ...[
                          const SizedBox(height: SBSpacing.md),
                          step.content!,
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
