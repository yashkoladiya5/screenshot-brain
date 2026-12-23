import 'dart:io';

import 'package:flutter/material.dart';

import '../design/tokens.dart';

/// A local-file image with a bounded decode, a skeleton placeholder and a
/// fade-in on first frame.
///
/// Every screenshot surface used to build the same `Image(ResizeImage(
/// FileImage(...)))` by hand, which meant:
/// * a blank (or white) hole while the file decoded — most visible when a
///   grid scrolls and new rows mount;
/// * four separate broken-image treatments, so a missing file looked
///   different on each screen;
/// * one screen forgetting [ResizeImage] and decoding a 1440x3040 capture for
///   a ~110dp tile.
///
/// [decodeWidth] is required so callers make that memory decision explicitly.
class SbFileImage extends StatelessWidget {
  const SbFileImage({
    super.key,
    required this.path,
    required this.decodeWidth,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.semanticLabel,
    this.errorBuilder,
    this.placeholderIcon = Icons.image_outlined,
    this.filterQuality = FilterQuality.low,
  });

  /// Absolute path of the image on disk.
  final String path;

  /// Longest edge (physical px) the codec decodes to. Never pass the native
  /// capture size for a thumbnail.
  final int decodeWidth;

  final BoxFit fit;
  final double? width;
  final double? height;

  /// Applied to both the placeholder and the decoded frame, so the skeleton
  /// and the image always share one shape.
  final BorderRadius? borderRadius;

  /// Announced as an image with this label when provided.
  final String? semanticLabel;

  /// Custom failure treatment; defaults to the shared broken-image block.
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;
  /// Glyph shown inside the skeleton while the file decodes.
  final IconData placeholderIcon;

  /// Decode/paint quality; defaults to low because these are usually
  /// downscaled thumbnails where bilinear filtering is wasted work.
  final FilterQuality filterQuality;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // ResizeImage asserts on a non-positive width and a pathological value
    // (a mis-computed layout constant) would decode a giant bitmap; clamp
    // the request into a sane window instead.
    final effectiveDecodeWidth = decodeWidth.isFinite && decodeWidth > 0
        ? decodeWidth.clamp(1, 4096)
        : 1024;
    Widget image = Image(
      image: ResizeImage(
        FileImage(File(path)),
        width: effectiveDecodeWidth,
        // Ask the codec for a cheap downscale instead of filtering a
        // full-resolution bitmap on every paint.
        allowUpscaling: false,
      ),
      fit: fit,
      width: width,
      height: height,
      filterQuality: filterQuality,
      // A missing file, a revoked sandbox or a zero-byte capture all land in
      // errorBuilder; the shared treatment keeps them recognisable.
      errorBuilder:
          errorBuilder ??
          (context, error, stack) => _Placeholder(
            icon: Icons.broken_image_rounded,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            background: theme.colorScheme.surfaceContainerHighest,
          ),
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        // A cached frame is painted synchronously; fading it would add a
        // needless animation to every scroll rebuild.
        if (wasSynchronouslyLoaded) return child;
        return Stack(
          fit: StackFit.expand,
          children: [
            _Placeholder(
              icon: placeholderIcon,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
              background: theme.colorScheme.surfaceContainerHighest,
            ),
            AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              // Reduced motion shows the decoded frame without the fade.
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: child,
            ),
          ],
        );
      },
    );

    // The frameBuilder receives the incoming constraints, not the Image's own
    // width/height. Wrapping in a SizedBox first means a caller-supplied size
    // bounds the skeleton Stack too; without it, an unbounded parent (the
    // detail preview inside a scroll view) forces an infinite-height layout.
    if (width != null || height != null) {
      image = SizedBox(width: width, height: height, child: image);
    }
    if (borderRadius != null) {
      image = ClipRRect(borderRadius: borderRadius!, child: image);
    }
    if (semanticLabel != null) {
      image = Semantics(image: true, label: semanticLabel, child: image);
    }
    return image;
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.icon,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: Center(
        child: Icon(icon, size: SBSizes.iconLg, color: color),
      ),
    );
  }
}
