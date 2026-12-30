import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// An error placeholder: a tinted badge with [icon] above an optional
/// [title] heading and [message], with a retry button when [onRetry] is
/// given.
///
/// The retry button is hidden when [retryLabel] is blank (so an unlabelled
/// button is never announced), and the whole column scrolls if space is
/// tight. Copy is announced to screen readers as a live region "title.
/// message" (or just the message when no title is set).
class SbErrorState extends StatelessWidget {
  /// The error message under the badge.
  final String message;

  /// Invoked by the retry button; null hides the button.
  final VoidCallback? onRetry;

  /// Optional heading above the message ("Could not load screenshots").
  final String? title;

  /// Custom retry label for actions better described as "Reload" or
  /// "Reconnect".
  final String retryLabel;

  /// Badge icon, overridable for non-fatal failures (offline, permissions).
  final IconData icon;

  const SbErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.title,
    this.retryLabel = 'Try Again',
    this.icon = Icons.error_outline_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final paddingXl = const EdgeInsets.all(SBSpacing.xl);
    final radiusXxl = BorderRadius.circular(SBRadius.xxl);
    final heightBox = const SizedBox(height: SBSpacing.lg);
    final trimmedTitle = title?.trim() ?? '';
    final hasTitle = trimmedTitle.isNotEmpty;
    final trimmedMessage = message.trim();
    // A blank label produced a filled button with no readable text, which
    // also announced as an unlabelled "button" to screen readers.
    final showRetry = onRetry != null && retryLabel.trim().isNotEmpty;
    return Semantics(
      container: true,
      liveRegion: true,
      label: hasTitle ? '$trimmedTitle. $trimmedMessage' : trimmedMessage,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SBSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: paddingXl,
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.3),
                  borderRadius: radiusXxl,
                ),
                child: Icon(icon, size: 40, color: colorScheme.error),
              ),
              if (hasTitle) ...[
                heightBox,
                Semantics(
                  header: true,
                  child: Text(
                    trimmedTitle,
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              const SizedBox(height: SBSpacing.sm),
              Text(
                trimmedMessage,
                style: textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              if (showRetry) ...[
                heightBox,
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: SBSizes.iconMd),
                  label: Text(retryLabel.trim()),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
