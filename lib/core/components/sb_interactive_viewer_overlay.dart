import 'package:flutter/material.dart';

/// A tap-to-zoom image overlay: tapping [child] pushes a transparent
/// full-screen route with a 90% black, tap-to-dismiss barrier containing an
/// [InteractiveViewer] (pinch and pan, scaled between [minScale] and
/// [maxScale]) and a white close button in the top-right corner, both tied
/// to the original widget by a [Hero].
///
/// The scale bounds are sanitised: non-finite values fall back to 0.5/4, an
/// inverted pair is swapped, and the minimum never drops below 0.01. The
/// [Hero] tag defaults to the child's hash code — pass a stable [heroTag]
/// when the same image appears in several overlays, or the Heroes will
/// clash during transitions. Announced to screen readers as a button
/// labelled [semanticLabel] (default "Open image fullscreen").
class SbInteractiveViewerOverlay extends StatelessWidget {
  /// The content shown inline and in the fullscreen viewer.
  final Widget child;

  /// Maximum zoom scale; defaults to 4.0.
  final double maxScale;

  /// Minimum zoom scale; defaults to 0.5.
  final double minScale;

  /// Optional accessibility label for the tappable preview.
  final String? semanticLabel;

  /// Optional Hero tag; defaults to the child's hash code. Pass a stable tag
  /// when the same image is rendered in more than one overlay.
  final Object? heroTag;

  const SbInteractiveViewerOverlay({
    super.key,
    required this.child,
    this.maxScale = 4.0,
    this.minScale = 0.5,
    this.semanticLabel,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final lower = minScale.isFinite ? minScale : 0.5;
    final upper = maxScale.isFinite ? maxScale : 4.0;
    final min = (lower < upper ? lower : upper).clamp(0.01, double.infinity);
    final max = (lower < upper ? upper : lower).clamp(min, double.infinity);
    final tag = heroTag ?? child.hashCode;
    void open() {
      Navigator.of(context).push(
        PageRouteBuilder(
          opaque: false,
          barrierColor: Colors.black.withValues(alpha: 0.9),
          barrierDismissible: true,
          pageBuilder: (context, _, _) {
            return Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    maxScale: max,
                    minScale: min,
                    child: Center(
                      child: Hero(tag: tag, child: child),
                    ),
                  ),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 16,
                  right: 16,
                  child: Material(
                    color: Colors.transparent,
                    child: IconButton(
                      tooltip: 'Close',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    return Semantics(
      button: true,
      label: semanticLabel ?? 'Open image fullscreen',
      onTap: open,
      child: GestureDetector(
        onTap: open,
        child: Hero(tag: tag, child: child),
      ),
    );
  }
}
