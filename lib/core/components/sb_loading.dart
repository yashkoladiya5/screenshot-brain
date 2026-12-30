import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A centered loading indicator: a circular spinner of [size] and
/// [strokeWidth] with an optional [message] below it.
///
/// With [progress] set (non-finite values degrade to the indeterminate
/// spinner) it shows determinate progress; [compact] tightens the message
/// gap and clamps it to one line, otherwise the message gets up to three
/// lines and both clamp their text scale to 1.2. [color] overrides the
/// theme's primary. Screen readers hear a live region with the message,
/// the percentage when determinate, or "Loading".
class SbLoading extends StatelessWidget {
  /// Optional message shown under the spinner.
  final String? message;

  /// Spinner diameter; defaults to 32.
  final double size;

  /// Compact mode drops the vertical gap for inline use in cards.
  final bool compact;

  /// Ring thickness; defaults to 3.
  final double strokeWidth;

  /// Optional indicator colour override; defaults to the primary tone.
  final Color? color;

  /// Determinate progress in `0..1`; null renders the indeterminate spinner.
  final double? progress;

  /// Accessibility announcement; defaults to the visible message.
  final String? semanticsLabel;

  const SbLoading({
    super.key,
    this.message,
    this.size = 32,
    this.compact = false,
    this.strokeWidth = 3,
    this.color,
    this.progress,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final heightBox = const SizedBox(height: SBSpacing.lg);
    final hasMessage = (message ?? '').trim().isNotEmpty;
    // Non-finite progress (NaN from a zero-length batch, Infinity from a
    // corrupted setting) must degrade to the indeterminate spinner: passing
    // it through to CircularProgressIndicator asserts and blanks the screen.
    final rawProgress = progress;
    final clampedProgress =
        rawProgress == null || !rawProgress.isFinite
        ? null
        : rawProgress.clamp(0.0, 1.0);
    final announcement =
        semanticsLabel ??
        (hasMessage
            ? clampedProgress == null
                  ? 'Loading. $message'
                  : 'Loading. $message. ${(clampedProgress * 100).round()}%'
            : 'Loading');

    return Semantics(
      container: true,
      liveRegion: true,
      label: announcement,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                strokeWidth: strokeWidth,
                color: color ?? colorScheme.primary,
                value: clampedProgress,
              ),
            ),
            if (hasMessage) ...[
              compact ? const SizedBox(height: SBSpacing.xs) : heightBox,
              Text(
                message!,
                textAlign: TextAlign.center,
                maxLines: compact ? 1 : 3,
                overflow: TextOverflow.ellipsis,
                textScaler: MediaQuery.textScalerOf(context).clamp(
                  maxScaleFactor: 1.2,
                ),
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
