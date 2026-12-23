import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbDivider extends StatelessWidget {
  final double height;
  final double thickness;
  final Color? color;
  final EdgeInsetsGeometry? padding;

  /// Leading inset of the rule, useful for aligning with list text that
  /// starts after an avatar.
  final double indent;

  /// Trailing inset of the rule.
  final double endIndent;

  const SbDivider({
    super.key,
    this.height = SBSpacing.lg,
    this.thickness = 1.0,
    this.color,
    this.padding,
    this.indent = 0,
    this.endIndent = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Honour the app's divider theme (thickness/color) and only fall back to
    // the color scheme when the theme leaves it unset, so a restyled theme
    // does not need to patch every divider call site.
    final themeDivider = theme.dividerTheme;
    final dividerColor =
        color ?? themeDivider.color ?? colorScheme.outlineVariant;
    final dividerThickness = thickness == 1.0
        ? (themeDivider.thickness ?? thickness)
        : thickness;

    // Divider asserts on negative height/thickness/indent; a caller
    // computing them from data would crash in release builds.
    double safeValue(double value, double fallback) =>
        value.isFinite && value > 0 ? value : fallback;

    Widget divider = Divider(
      height: safeValue(height, SBSpacing.lg),
      thickness: dividerThickness.isFinite && dividerThickness > 0
          ? dividerThickness
          : 1.0,
      color: dividerColor,
      indent: indent.isFinite && indent > 0 ? indent : 0,
      endIndent: endIndent.isFinite && endIndent > 0 ? endIndent : 0,
    );

    if (padding != null) {
      divider = Padding(padding: padding!, child: divider);
    }

    // A rule carries no information for assistive tech; announcing it just
    // adds noise between list rows.
    return ExcludeSemantics(child: divider);
  }
}
