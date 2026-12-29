import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A horizontal row of circular color swatches for choosing one [Color]:
/// the selected swatch grows slightly, gains a white ring, a colored glow
/// and a contrast-aware check mark, and tapping any swatch reports it via
/// [onColorSelected].
///
/// Each swatch is announced to screen readers as a selected button labelled
/// with its hex value ("Color #RRGGBB"); selection is compared by ARGB so
/// equal colors in different color spaces still match. The row scrolls
/// horizontally when it overflows, selection animations are 200 ms (instant
/// under reduced motion), and non-finite or non-positive [itemSize] and
/// [spacing] collapse to zero.
class SbColorPicker extends StatelessWidget {
  /// The swatches to render, left to right.
  final List<Color> colors;

  /// The swatch to highlight as selected.
  final Color selectedColor;

  /// Called with the tapped color.
  final ValueChanged<Color> onColorSelected;

  /// Each swatch's diameter; defaults to `36` (the selected swatch grows
  /// by 8).
  final double itemSize;

  /// The gap between swatches; defaults to [SBSpacing.sm].
  final double spacing;

  const SbColorPicker({
    super.key,
    required this.colors,
    required this.selectedColor,
    required this.onColorSelected,
    this.itemSize = 36.0,
    this.spacing = SBSpacing.sm,
  });

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration motionDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    // The < 0 guard let NaN through (NaN < 0 is false) into the
    // swatch boxes; require a finite, positive value.
    final size = itemSize.isFinite && itemSize > 0 ? itemSize : 0.0;
    final gap = spacing.isFinite && spacing > 0 ? spacing : 0.0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: colors.map((color) {
          final isSelected = color.toARGB32() == selectedColor.toARGB32();
          final String hex = color.toARGB32().toRadixString(16).padLeft(8, '0');
          final String label = 'Color #${hex.substring(2).toUpperCase()}';

          return Semantics(
            button: true,
            selected: isSelected,
            label: label,
            onTap: () => onColorSelected(color),
            excludeSemantics: true,
            child: Padding(
              padding: EdgeInsets.only(right: gap),
              child: GestureDetector(
                onTap: () => onColorSelected(color),
                child: AnimatedContainer(
                  duration: motionDuration,
                  curve: Curves.easeInOut,
                  width: isSelected ? size + 8 : size,
                  height: isSelected ? size + 8 : size,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: isSelected ? 3.0 : 1.0,
                    ),
                    boxShadow: [
                      if (isSelected)
                        BoxShadow(
                          color: color.withValues(alpha: 0.5),
                          blurRadius: 8.0,
                          spreadRadius: 2.0,
                        )
                      else
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4.0,
                          offset: const Offset(0, 2),
                        ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          size: size * 0.5,
                          color: color.computeLuminance() > 0.5
                              ? Colors.black87
                              : Colors.white,
                        )
                      : null,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
