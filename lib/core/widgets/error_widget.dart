import 'package:flutter/material.dart';

import '../design/tokens.dart';
import '../utils/context_extensions.dart';

/// Consistent error-state presentation with a real, wired-in retry action.
///
/// Backward compatible with `AppErrorWidget(message: ..., onRetry: ...)`;
/// adds an optional [title], custom [icon], [iconSize] and [retryLabel],
/// plus a screen-reader [semanticsLabel]. When [onRetry] is provided a
/// filled "Try Again" (or [retryLabel]) button is rendered and invokes it.
///
/// The body is scrollable so that a long `error.toString()` dump on a small
/// surface (320x480) never clips the content and the retry action always
/// stays reachable.
class AppErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  /// Optional heading above the error message; hidden when null.
  final String? title;

  /// Badge icon; override for different failure kinds.
  final IconData icon;

  /// Badge icon size; defaults to the state-family size (40).
  final double? iconSize;

  /// Label of the retry button; defaults to `Try Again`.
  final String? retryLabel;

  /// Accessibility announcement; defaults to the [message].
  final String? semanticsLabel;

  /// Dense layout for inline failures (a failed card, a list footer): the
  /// icon badge shrinks and the retry button becomes a text button so the
  /// widget does not dominate the surrounding content.
  final bool compact;

  /// Optional secondary action rendered next to the retry button, e.g.
  /// "Report" or "Open settings".
  final Widget? secondaryAction;

  const AppErrorWidget({
    super.key,
    required this.message,
    this.onRetry,
    this.title,
    this.icon = Icons.error_outline_rounded,
    this.iconSize,
    this.retryLabel,
    this.semanticsLabel,
    this.compact = false,
    this.secondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final badgeSize = compact ? SBSpacing.xxl : SBSpacing.xxxl;
    final padding = compact
        ? const EdgeInsets.symmetric(
            horizontal: SBSpacing.lg,
            vertical: SBSpacing.md,
          )
        : const EdgeInsets.symmetric(
            horizontal: SBSpacing.xxxl,
            vertical: SBSpacing.xxl,
          );

    return Semantics(
      container: true,
      label: semanticsLabel ?? message,
      child: Center(
        child: SingleChildScrollView(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(compact ? SBSpacing.sm : SBSpacing.xl),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(SBRadius.xxl),
                ),
                child: Icon(
                  icon,
                  size: iconSize ?? (compact ? badgeSize / 2 : 40),
                  color: colorScheme.error,
                ),
              ),
              if (title != null) ...[
                SizedBox(height: compact ? SBSpacing.sm : SBSpacing.xl),
                Text(
                  title!,
                  style: compact
                      ? textTheme.titleMedium
                      : textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
              ],
              SizedBox(height: compact ? SBSpacing.xs : SBSpacing.lg),
              Text(
                message,
                style: compact ? textTheme.bodyMedium : textTheme.bodyLarge,
                textAlign: TextAlign.center,
                maxLines: compact ? 3 : null,
                overflow: compact ? TextOverflow.ellipsis : null,
              ),
              if (onRetry != null || secondaryAction != null) ...[
                SizedBox(height: compact ? SBSpacing.md : SBSpacing.xxl),
                Wrap(
                  spacing: SBSpacing.sm,
                  runSpacing: SBSpacing.sm,
                  alignment: WrapAlignment.center,
                  children: [
                    if (onRetry != null)
                      compact
                          ? TextButton.icon(
                              key: const Key('appErrorRetryButton'),
                              onPressed: onRetry,
                              icon: const Icon(
                                Icons.refresh_rounded,
                                size: SBSizes.iconSm,
                              ),
                              label: Text(retryLabel ?? 'Try Again'),
                            )
                          : FilledButton.icon(
                              key: const Key('appErrorRetryButton'),
                              onPressed: onRetry,
                              icon: const Icon(
                                Icons.refresh_rounded,
                                size: SBSizes.iconMd,
                              ),
                              label: Text(retryLabel ?? 'Try Again'),
                            ),
                    ?secondaryAction,
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
