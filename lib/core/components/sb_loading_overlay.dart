import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// Wraps [child] with a full-cover loading card: a translucent barrier over
/// the page plus a centered card holding a determinate or indeterminate
/// progress indicator
/// and optional [loadingText].
///
/// The overlay is announced to screen readers as a live region — either
/// [semanticsLabel], or a generated "Loading… N%" announcement built from
/// [loadingText] and [progress]. Non-finite [progress] falls back to the
/// indeterminate spinner instead of asserting inside `CircularProgressIndicator`.
class SbLoadingOverlay extends StatelessWidget {
  /// The page content the overlay covers.
  final Widget child;

  /// Whether the overlay and its barrier are shown.
  final bool isLoading;

  /// Optional copy shown under the indicator, limited to two lines.
  final String? loadingText;

  /// Blocks interaction behind the overlay; off lets the user keep tapping
  /// through a non-critical background refresh.
  final bool absorbPointer;

  /// Optional determinate progress in `0..1`; null shows the spinner.
  final double? progress;

  /// Barrier tint between the page and the loading card.
  final Color? barrierColor;

  /// Accessibility announcement; defaults to [loadingText] or `Loading`.
  final String? semanticsLabel;

  const SbLoadingOverlay({
    super.key,
    required this.child,
    required this.isLoading,
    this.loadingText,
    this.absorbPointer = true,
    this.progress,
    this.barrierColor,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // Treat non-finite progress as indeterminate; a NaN value asserts inside
    // CircularProgressIndicator and would leave the overlay card empty.
    final rawProgress = progress;
    final clampedProgress =
        rawProgress == null || !rawProgress.isFinite
        ? null
        : rawProgress.clamp(0.0, 1.0);
    final announcement =
        semanticsLabel ??
        (loadingText == null
            ? 'Loading'
            : clampedProgress == null
            ? 'Loading. $loadingText'
            : 'Loading. $loadingText. ${(clampedProgress * 100).round()}%');

    return Stack(
      children: [
        if (isLoading && absorbPointer)
          const ModalBarrier(dismissible: false, color: Colors.transparent),
        child,
        if (isLoading)
          Positioned.fill(
            child: Semantics(
              container: true,
              label: announcement,
              liveRegion: true,
              // The visual card repeats the label as a Text; excluding it
              // stops TalkBack/VoiceOver announcing the loading copy twice.
              excludeSemantics: true,
              child: Container(
                color:
                    barrierColor ?? colorScheme.surface.withValues(alpha: 0.6),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 240),
                    padding: const EdgeInsets.all(SBSpacing.xl),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(SBRadius.lg),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.shadow.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          color: colorScheme.primary,
                          value: clampedProgress,
                        ),
                        if (loadingText != null) ...[
                          const SizedBox(height: SBSpacing.md),
                          Text(
                            loadingText!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 1.2),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
