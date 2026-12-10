import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  /// Optional heading above the message ("Could not load screenshots").
  final String? title;

  /// Custom retry label for actions better described as "Reload" or
  /// "Reconnect".
  final String retryLabel;

  const SbErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.title,
    this.retryLabel = 'Try Again',
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final paddingXl = const EdgeInsets.all(SBSpacing.xl);
    final radiusXxl = BorderRadius.circular(SBRadius.xxl);
    final heightBox = const SizedBox(height: SBSpacing.lg);
    return Semantics(
      container: true,
      liveRegion: true,
      label: title == null ? message : '$title. $message',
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
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 40,
                  color: colorScheme.error,
                ),
              ),
              if (title != null) ...[
                heightBox,
                Semantics(
                  header: true,
                  child: Text(
                    title!,
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              const SizedBox(height: SBSpacing.sm),
              Text(
                message,
                style: textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                heightBox,
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: SBSizes.iconMd),
                  label: Text(retryLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
