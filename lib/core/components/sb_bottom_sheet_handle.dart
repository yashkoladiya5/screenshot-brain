import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// The small grab-handle pill shown at the top of a bottom sheet.
///
/// The pill is centered in a full-width row so it stays put regardless of
/// the sheet's padding, and non-finite or non-positive [width]/[height]
/// collapse to zero instead of asserting inside the container. Without a
/// [semanticLabel] the handle is treated as decorative and excluded from
/// the semantics tree.
class SbBottomSheetHandle extends StatelessWidget {
  /// The pill's width; defaults to `40`.
  final double width;

  /// The pill's height; defaults to `4`.
  final double height;

  /// The pill's color; defaults to 50% alpha `colorScheme.outlineVariant`.
  final Color? color;

  /// Outer padding around the pill; defaults to a small vertical inset.
  final EdgeInsetsGeometry padding;

  /// Optional accessibility label. When null the handle is treated as
  /// decorative and excluded from the semantics tree, since the sheet itself
  /// already announces its purpose.
  final String? semanticLabel;

  const SbBottomSheetHandle({
    super.key,
    this.width = 40.0,
    this.height = 4.0,
    this.color,
    this.padding = const EdgeInsets.symmetric(vertical: SBSpacing.sm),
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Negative/NaN dimensions assert inside Container.
    final pillWidth = width.isFinite && width > 0 ? width : 0.0;
    final pillHeight = height.isFinite && height > 0 ? height : 0.0;
    final handle = Container(
      width: double.infinity,
      alignment: Alignment.center,
      padding: padding,
      child: Container(
        width: pillWidth,
        height: pillHeight,
        decoration: BoxDecoration(
          color: color ?? colorScheme.outlineVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(SBRadius.full),
        ),
      ),
    );

    final label = semanticLabel?.trim();
    if (label == null || label.isEmpty) {
      return ExcludeSemantics(child: handle);
    }
    return Semantics(label: label, child: handle);
  }
}
