import 'package:flutter/material.dart';

class SbInteractiveViewerOverlay extends StatelessWidget {
  final Widget child;
  final double maxScale;
  final double minScale;

  /// Optional accessibility label for the tappable preview.
  final String? semanticLabel;

  const SbInteractiveViewerOverlay({
    super.key,
    required this.child,
    this.maxScale = 4.0,
    this.minScale = 0.5,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final lower = minScale.isFinite ? minScale : 0.5;
    final upper = maxScale.isFinite ? maxScale : 4.0;
    final min = lower < upper ? lower : upper;
    final max = lower < upper ? upper : lower;
    return Semantics(
      button: true,
      label: semanticLabel ?? 'Open image fullscreen',
      child: GestureDetector(
        onTap: () {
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
                          child: Hero(tag: child.hashCode, child: child),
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
        },
        child: Hero(tag: child.hashCode, child: child),
      ),
    );
  }
}
