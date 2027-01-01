import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A themed tooltip: hovering or long-pressing [child] shows [message] in a
/// 90%-opaque on-surface bubble with a small radius, label-small text in
/// the surface color and compact padding (horizontal md, vertical sm by
/// default), above the child unless [preferBelow] is set.
///
/// The tooltip's own semantics are excluded and replaced with a single
/// accessible label — [semanticLabel] when given, otherwise [message] — so
/// screen readers do not read the tip twice; a blank label creates no empty
/// semantics node. [waitDuration], [showDuration], [triggerMode],
/// [enableFeedback] and [decoration] pass straight through to the
/// underlying [Tooltip].
class SbTooltip extends StatelessWidget {
  /// The widget the tooltip wraps.
  final Widget child;

  /// The tooltip text.
  final String message;

  /// Whether the tooltip prefers to appear below the child; defaults to
  /// above.
  final bool preferBelow;

  /// Padding inside the bubble; defaults to md horizontal, sm vertical.
  final EdgeInsetsGeometry? padding;

  /// Optional accessibility label when the tooltip text alone is too terse
  /// for a screen reader (e.g. an icon glyph).
  final String? semanticLabel;

  /// Delay before the tooltip appears on long-press/hover.
  final Duration? waitDuration;

  /// How long the tooltip stays visible after it appears.
  final Duration? showDuration;

  /// What gesture opens the tooltip; defaults to the platform behaviour.
  final TooltipTriggerMode? triggerMode;

  /// Whether to play the platform's haptic feedback on long-press.
  final bool enableFeedback;

  /// Optional background override; defaults to the app's tooltip theme.
  final Decoration? decoration;

  const SbTooltip({
    super.key,
    required this.child,
    required this.message,
    this.preferBelow = false,
    this.padding,
    this.semanticLabel,
    this.waitDuration,
    this.showDuration,
    this.triggerMode,
    this.enableFeedback = true,
    this.decoration,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    // Tooltip renders its own semantics node. Suppress it and announce the
    // explicit label instead so assistive tech does not read the message
    // twice for icon-only controls.
    // A blank message must not create an empty semantics node that focus can
    // land on with nothing to announce.
    final label = (semanticLabel ?? message).trim();
    return Semantics(
      label: label.isEmpty ? null : label,
      child: Tooltip(
        message: message,
        preferBelow: preferBelow,
        waitDuration: waitDuration,
        showDuration: showDuration,
        triggerMode: triggerMode,
        enableFeedback: enableFeedback,
        excludeFromSemantics: true,
        padding:
            padding ??
            const EdgeInsets.symmetric(
              horizontal: SBSpacing.md,
              vertical: SBSpacing.sm,
            ),
        decoration:
            decoration ??
            BoxDecoration(
              color: colorScheme.onSurface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(SBRadius.sm),
            ),
        textStyle: textTheme.labelSmall?.copyWith(color: colorScheme.surface),
        child: child,
      ),
    );
  }
}
