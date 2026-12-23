import 'package:flutter/material.dart';

import '../design/tokens.dart';
import '../utils/context_extensions.dart';

/// Consistent loading state of the shared widget family.
///
/// Backward compatible with `LoadingWidget(message: ...)`; adds optional
/// [icon] (rendered above the indicator as a contextual hint), indicator
/// sizing via [indicatorSize] / [strokeWidth], and a screen-reader
/// [semanticsLabel] (defaults to `Loading`).
///
/// The body is scrollable so a long `message` on a small surface (320x480)
/// never clips. The spinner animates through the indicator's own controller,
/// which is disposed with the widget and pauses when it is offstage, so there
/// is no leaked ticker to manage here.
class LoadingWidget extends StatelessWidget {
  final String? message;

  /// Optional contextual icon shown above the spinner; hidden when null.
  final IconData? icon;

  /// Diameter of the circular indicator; defaults to 32.
  final double indicatorSize;

  /// Stroke width of the circular indicator; defaults to 3.
  final double strokeWidth;

  /// Accessibility announcement; defaults to `Loading` (+ message).
  final String? semanticsLabel;

  /// Dense layout for inline/list placeholders: no icon, tighter padding and
  /// a smaller default indicator. Useful inside cards and list tiles where
  /// the full-screen treatment would dominate the surface.
  final bool compact;

  /// Optional progress in `0..1`. When set, a determinate indicator is drawn
  /// instead of the indeterminate spinner, so long OCR batches can report how
  /// far along they are without a second widget.
  final double? progress;

  /// Optional caption rendered under [message] in a smaller, dimmer style.
  /// Used for secondary detail such as "12 of 48 screenshots".
  final String? detail;

  /// Optional label for a quiet cancel action, e.g. aborting a long scan.
  final String? cancelLabel;

  /// Invoked when the [cancelLabel] action is tapped.
  final VoidCallback? onCancel;

  const LoadingWidget({
    super.key,
    this.message,
    this.icon,
    this.indicatorSize = 32,
    this.strokeWidth = 3,
    this.semanticsLabel,
    this.compact = false,
    this.progress,
    this.detail,
    this.cancelLabel,
    this.onCancel,
  });

  /// A centred spinner with no message, for small surfaces (chips, tiles).
  const LoadingWidget.spinner({super.key, this.indicatorSize = 20})
    : message = null,
      icon = null,
      strokeWidth = 2,
      semanticsLabel = null,
      compact = true,
      progress = null,
      detail = null,
      cancelLabel = null,
      onCancel = null;

  /// A single-line inline spinner for buttons and list rows.
  const LoadingWidget.inline({super.key, this.message})
    : icon = null,
      indicatorSize = 16,
      strokeWidth = 2,
      semanticsLabel = null,
      compact = true,
      progress = null,
      detail = null,
      cancelLabel = null,
      onCancel = null;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final effectiveIcon = compact ? null : icon;
    // SizedBox/CircularProgressIndicator assert on non-positive dimensions,
    // so a mis-computed size or stroke degrades to the family defaults
    // instead of taking the loading state down with it.
    final effectiveIndicatorSize = indicatorSize.isFinite && indicatorSize > 0
        ? indicatorSize.clamp(8.0, 200.0)
        : (compact ? 20.0 : 32.0);
    final effectiveStrokeWidth = strokeWidth.isFinite && strokeWidth > 0
        ? strokeWidth.clamp(1.0, effectiveIndicatorSize / 2)
        : 2.0;
    // `clamp` propagates NaN, and a NaN `value` asserts inside
    // CircularProgressIndicator. A progress value restored from storage or
    // computed from a zero-length batch can be non-finite, so treat anything
    // outside 0..1 as indeterminate instead of crashing the loading state.
    final rawProgress = progress;
    final clampedProgress =
        rawProgress == null || !rawProgress.isFinite
        ? null
        : rawProgress.clamp(0.0, 1.0);
    final percentLabel = clampedProgress == null
        ? null
        : '${(clampedProgress * 100).round()}%';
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
      label:
          semanticsLabel ??
          (message == null
              ? 'Loading'
              : percentLabel == null
              ? 'Loading. $message'
              : 'Loading. $message. $percentLabel complete'),
      child: Center(
        child: SingleChildScrollView(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (effectiveIcon != null) ...[
                Icon(
                  effectiveIcon,
                  size: SBSizes.iconXl,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
                const SizedBox(height: SBSpacing.lg),
              ],
              SizedBox(
                width: effectiveIndicatorSize,
                height: effectiveIndicatorSize,
                child: CircularProgressIndicator(
                  strokeWidth: effectiveStrokeWidth,
                  color: colorScheme.primary,
                  value: clampedProgress,
                ),
              ),
              if (message != null) ...[
                SizedBox(height: compact ? SBSpacing.sm : SBSpacing.lg),
                Text(
                  message!,
                  style: (compact ? textTheme.bodySmall : textTheme.bodyMedium)
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                  maxLines: compact ? 1 : null,
                  overflow: compact ? TextOverflow.ellipsis : null,
                  // The compact single-line message sits inside list rows
                  // and tiles; clamp it like the rest of the family so a 2x
                  // scale factor cannot clip it mid-word.
                  textScaler: compact
                      ? MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.2)
                      : null,
                ),
              ],
              if (detail != null) ...[
                const SizedBox(height: SBSpacing.xxs),
                Text(
                  detail!,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (cancelLabel != null && onCancel != null) ...[
                const SizedBox(height: SBSpacing.sm),
                TextButton(
                  onPressed: onCancel,
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.onSurfaceVariant,
                    // The quiet cancel action sits below a spinner and can be
                    // mis-tapped; keep it at the shared minimum touch target
                    // like every other action in the state-widget family.
                    minimumSize: const Size(0, SBSizes.minTouchTarget),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(cancelLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// TalkBack/VoiceOver label for the current state, exposed so the parent
  /// screen can mirror it in a live region or app-bar subtitle.
  String get announcementText {
    if (message == null) return 'Loading';
    final raw = progress;
    final clamped = raw == null || !raw.isFinite
        ? null
        : raw.clamp(0.0, 1.0);
    if (clamped == null) return 'Loading. $message';
    return 'Loading. $message. ${(clamped * 100).round()}% complete';
  }
}

/// Ready-made loading copy for the screens that all say "just a moment", so
/// the wording and the icon stay consistent across tabs.
extension LoadingMessages on LoadingWidget {
  /// True when this loader is showing a determinate progress bar rather than
  /// an indeterminate spinner. Mirrors the [build] guard: a non-finite value
  /// (NaN from a zero-length batch, infinity from a bad division) renders the
  /// indeterminate spinner and must not count as determinate here.
  bool get showsDeterminateProgress {
    final value = progress;
    return value != null && value.isFinite && value >= 0 && value <= 1;
  }
}
