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

    final dividerColor = color ?? colorScheme.outlineVariant;

    Widget divider = Divider(
      height: height,
      thickness: thickness,
      color: dividerColor,
      indent: indent,
      endIndent: endIndent,
    );

    if (padding != null) {
      divider = Padding(padding: padding!, child: divider);
    }

    return divider;
  }
}
