import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A centered empty-state placeholder: an icon in a rounded tinted tile, a
/// headline, optional supporting copy and an optional call to action.
///
/// The action renders as a custom [action] widget when given, otherwise as a
/// filled button built from [actionLabel] + [onAction] (both required for
/// the button to appear). The text block is announced to screen readers as
/// a single live region "title. subtitle" with the title as a header — the
/// action announces its own label, so it is deliberately left out of the
/// region — and the content is wrapped in a scroll view so it degrades
/// gracefully in short viewports.
class SbEmptyState extends StatelessWidget {
  /// The icon shown in the tinted tile above the text.
  final IconData icon;

  /// The headline, announced to screen readers as a header.
  final String title;

  /// Optional supporting copy under the headline.
  final String? subtitle;

  /// Label of the fallback filled button; only used when [action] is null
  /// and [onAction] is set.
  final String? actionLabel;

  /// Callback of the fallback filled button; only used when [action] is
  /// null and [actionLabel] is set.
  final VoidCallback? onAction;

  /// Optional custom action widget; takes precedence over
  /// [actionLabel]/[onAction].
  final Widget? action;

  const SbEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final paddingValue = const EdgeInsets.all(SBSpacing.xl);
    final borderRadius = BorderRadius.circular(SBRadius.xxl);
    return Semantics(
      container: true,
      liveRegion: true,
      // The action announces its own label; including it here read the CTA
      // twice.
      label: [title, ?subtitle].join('. '),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: SBSpacing.xxxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: paddingValue,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: borderRadius,
                      ),
                      child: Icon(
                        icon,
                        size: 40,
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: SBSpacing.xl),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: SBSpacing.sm),
                      Text(
                        subtitle!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: SBSpacing.xxl),
                action!,
              ] else if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: SBSpacing.xxl),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
