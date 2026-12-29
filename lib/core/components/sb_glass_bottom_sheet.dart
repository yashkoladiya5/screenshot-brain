import 'dart:ui';
import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A frosted-glass bottom sheet body: a translucent [tintColor] surface
/// with a Gaussian [BackdropFilter] blur behind it, rounded top corners, a
/// subtle top edge highlight and a decorative drag handle.
///
/// The sheet respects the device's bottom safe-area padding. [blurAmount]
/// collapses to zero on non-finite or non-positive input and [opacity] is
/// clamped to `0..1` (non-finite falls back to the default `0.6`). Use
/// [show] to present it as a modal.
class SbGlassBottomSheet extends StatelessWidget {
  /// The sheet's content.
  final Widget child;

  /// The background blur strength; defaults to `20`.
  final double blurAmount;

  /// The surface's opacity; defaults to `0.6`.
  final double opacity;

  /// The surface tint; defaults to `colorScheme.surface`.
  final Color? tintColor;

  const SbGlassBottomSheet({
    super.key,
    required this.child,
    this.blurAmount = 20.0,
    this.opacity = 0.6,
    this.tintColor,
  });

  /// Presents [child] inside an [SbGlassBottomSheet] as a modal bottom
  /// sheet and completes with the sheet's pop value.
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    double blurAmount = 20.0,
    double opacity = 0.6,
    Color? tintColor,
    bool isScrollControlled = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: isScrollControlled,
      builder: (context) => SbGlassBottomSheet(
        blurAmount: blurAmount,
        opacity: opacity,
        tintColor: tintColor,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final tint = tintColor ?? colorScheme.surface;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final blur = blurAmount.isFinite && blurAmount > 0 ? blurAmount : 0.0;
    final alpha = opacity.isFinite ? opacity.clamp(0.0, 1.0) : 0.6;

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(SBRadius.xl),
        topRight: Radius.circular(SBRadius.xl),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          decoration: BoxDecoration(
            color: tint.withValues(alpha: alpha),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(SBRadius.xl),
              topRight: Radius.circular(SBRadius.xl),
            ),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          padding: EdgeInsets.only(
            top: SBSpacing.md,
            bottom: bottomPadding > 0 ? bottomPadding : SBSpacing.md,
            left: SBSpacing.md,
            right: SBSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle (decorative; the sheet content carries meaning)
              ExcludeSemantics(
                child: Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: SBSpacing.lg),
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(SBRadius.full),
                  ),
                ),
              ),
              // Content: Flexible lets a tall list shrink instead of
              // overflowing the min-height column.
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
