import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A section separator: [text] centred between two rules that stretch to
/// the edges, with [padding] of vertical breathing room.
///
/// The text is uppercased by default ([preserveCase] keeps names and codes
/// as typed), clamped to one line with an ellipsis and a 1.2 text scale.
/// Rule color defaults to the theme's divider color (or a half-alpha
/// outline variant), and the label is announced to screen readers as a
/// header using [semanticLabel] or the visible text.
class SbDividerText extends StatelessWidget {
  /// The separator label shown between the rules.
  final String text;

  /// Vertical padding around the whole row; defaults to [SBSpacing.md].
  final double padding;

  /// Skips the uppercase transform for copy that is already cased (names,
  /// model codes).
  final bool preserveCase;

  /// Optional rule colour; defaults to the theme's divider colour.
  final Color? color;

  /// Optional accessibility label; defaults to the visible text.
  final String? semanticLabel;

  const SbDividerText({
    super.key,
    required this.text,
    this.padding = SBSpacing.md,
    this.preserveCase = false,
    this.color,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final divider = Expanded(
      child: Divider(
        color:
            color ??
            theme.dividerTheme.color ??
            colorScheme.outlineVariant.withValues(alpha: 0.5),
        thickness: SBSizes.dividerThickness,
      ),
    );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: padding),
      child: Row(
        children: [
          divider,
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SBSpacing.md),
              child: Semantics(
                header: true,
                label: semanticLabel ?? text,
                excludeSemantics: true,
                child: Text(
                  preserveCase ? text : text.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.2),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ),
          divider,
        ],
      ),
    );
  }
}
