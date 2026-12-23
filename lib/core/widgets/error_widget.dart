import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  /// Optional technical detail (exception text, status code) shown under the
  /// message in a monospace-ish caption. Kept separate from [message] so the
  /// user-facing copy stays short while the detail remains available.
  final String? details;

  /// When true the [details] block is collapsed behind a "Show details"
  /// toggle, which keeps the default state calm for non-technical users.
  final bool collapsibleDetails;

  /// Lets the caller offer a copy-to-clipboard affordance next to the
  /// details, so a user can paste the failure into a bug report instead of
  /// trying to select text inside a scroll view.
  final bool allowCopyDetails;

  /// Called after [allowCopyDetails] copies the details, e.g. to show a
  /// confirmation snackbar. Defaults to nothing when omitted.
  final VoidCallback? onDetailsCopied;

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
    this.details,
    this.collapsibleDetails = true,
    this.allowCopyDetails = true,
    this.onDetailsCopied,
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

    final hasDetails = details != null && details!.trim().isNotEmpty;

    return Semantics(
      container: true,
      liveRegion: true,
      // The heading is part of what the user needs announced; the previous
      // label dropped it, so screen-reader users never heard the failure
      // title shown visually above the message.
      label: semanticsLabel ??
          (title == null ? message : '${title!.trim()}. $message'),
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
                  // Same scale clamp as the message: a long failure title at
                  // 2x text scale used to push the badge out of the viewport.
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.2),
                ),
              ],
              SizedBox(height: compact ? SBSpacing.xs : SBSpacing.lg),
              Text(
                message,
                style: compact ? textTheme.bodyMedium : textTheme.bodyLarge,
                textAlign: TextAlign.center,
                maxLines: compact ? 3 : null,
                overflow: compact ? TextOverflow.ellipsis : null,
                // Compact errors sit inside cards and list footers; clamp
                // like the rest of the state-widget family so a large scale
                // factor cannot clip the message mid-word.
                textScaler: compact
                    ? MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.2)
                    : null,
              ),
              if (hasDetails) ...[
                SizedBox(height: compact ? SBSpacing.sm : SBSpacing.md),
                if (collapsibleDetails)
                  Theme(
                    data: Theme.of(
                      context,
                    ).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      key: const Key('appErrorDetails'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(
                        'Show details',
                        style: textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      children: [
                        _detailsBlock(context, textTheme, colorScheme),
                      ],
                    ),
                  )
                else
                  _detailsBlock(context, textTheme, colorScheme),
              ],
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
                              style: TextButton.styleFrom(
                                minimumSize: const Size(
                                  0,
                                  SBSizes.minTouchTarget,
                                ),
                                tapTargetSize: MaterialTapTargetSize.padded,
                              ),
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

  Widget _detailsBlock(
    BuildContext context,
    TextTheme textTheme,
    ColorScheme colorScheme,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SBSpacing.sm),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(SBRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            details!.trim(),
            maxLines: 8,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontFamily: 'monospace',
              height: 1.35,
            ),
          ),
          if (allowCopyDetails)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: const Key('appErrorCopyDetails'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: SBSpacing.sm),
                ),
                onPressed: () async {
                  // Clipboard access is unavailable on some embedded/web
                  // hosts and throws MissingPluginException; a failed copy
                  // must not take the error screen down with it.
                  try {
                    await Clipboard.setData(
                      ClipboardData(text: details!.trim()),
                    );
                    onDetailsCopied?.call();
                  } catch (error, stack) {
                    debugPrint('[AppErrorWidget] Copy failed: $error\n$stack');
                  }
                },
                icon: const Icon(Icons.copy_rounded, size: SBSizes.iconSm),
                label: const Text('Copy'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Copy helpers for the details block, exposed so the copy action and tests
/// share one definition of what gets copied.
extension ErrorDetailsCopy on AppErrorWidget {
  /// The trimmed detail text that the copy button places on the clipboard.
  String? get copyableDetails {
    final value = details?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  /// True when the copy affordance should be rendered at all.
  bool get canCopy => allowCopyDetails && copyableDetails != null;
}
