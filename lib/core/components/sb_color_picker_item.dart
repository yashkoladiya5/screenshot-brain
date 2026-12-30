import 'package:flutter/material.dart';

/// One swatch in a color picker: a circle of [color] that calls [onTap]
/// when tapped.
///
/// [isSelected] draws a 3 px on-surface ring, a colored glow and a checkmark
/// inked for contrast against the swatch (black on light colors, white on
/// dark); the selection state animates over 200 ms (instantly under reduced
/// motion). A negative [size] renders as zero. Screen readers hear it as a
/// selected/unselected button labelled "Color #RRGGBB".
class SbColorPickerItem extends StatelessWidget {
  /// Fill color of the swatch.
  final Color color;

  /// Whether this swatch is the selected one.
  final bool isSelected;

  /// Invoked when the swatch is tapped.
  final VoidCallback onTap;

  /// Diameter of the swatch; defaults to 40.
  final double size;

  const SbColorPickerItem({
    super.key,
    required this.color,
    required this.isSelected,
    required this.onTap,
    this.size = 40.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Determine checkmark color based on background luminance
    final checkColor = color.computeLuminance() > 0.5
        ? Colors.black87
        : Colors.white;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final String hex = color.toARGB32().toRadixString(16).padLeft(8, '0');
    final String label = 'Color #${hex.substring(2).toUpperCase()}';
    final itemSize = size < 0 ? 0.0 : size;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          width: itemSize,
          height: itemSize,
          margin: const EdgeInsets.all(4.0),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? colorScheme.onSurface : Colors.transparent,
              width: isSelected ? 3 : 0,
            ),
            boxShadow: [
              if (isSelected)
                BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 8,
                  spreadRadius: 2,
                )
              else
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
            ],
          ),
          child: isSelected
              ? Icon(
                  Icons.check_rounded,
                  color: checkColor,
                  size: itemSize * 0.6,
                )
              : null,
        ),
      ),
    );
  }
}
