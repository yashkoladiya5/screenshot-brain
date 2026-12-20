import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbTab extends StatelessWidget {
  final String label;
  final int count;

  /// Renders the label in the selected tone; the owning TabBar already paints
  /// the indicator, so this only needs to nudge weight.
  final bool selected;

  /// Optional accessibility label; defaults to the visible label, with the
  /// count appended so screen readers announce "Bills, 12".
  final String? semanticLabel;

  /// Caps the badge at `999+` so a large library does not widen the tab.
  final int maxCountDisplay;

  const SbTab({
    super.key,
    required this.label,
    this.count = 0,
    this.selected = false,
    this.semanticLabel,
    this.maxCountDisplay = 999,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final widthBox = const SizedBox(width: SBSpacing.xs);
    final borderRadius = BorderRadius.circular(SBRadius.full);
    // Negative counts come from stale aggregates; render them as empty
    // rather than a literal "-3" chip.
    final safeCount = count < 0 ? 0 : count;
    final safeMax = maxCountDisplay < 0 ? 0 : maxCountDisplay;
    final countLabel = safeCount > safeMax ? '$safeMax+' : '$safeCount';
    final announcement =
        semanticLabel ?? (safeCount > 0 ? '$label, $safeCount' : label);

    return Semantics(
      selected: selected,
      label: announcement,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context).clamp(
                maxScaleFactor: 1.3,
              ),
              style: textTheme.titleSmall?.copyWith(
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
                fontWeight: selected
                    ? SBTypography.weightSemibold
                    : SBTypography.weightMedium,
              ),
            ),
          ),
          if (safeCount > 0) ...[
            widthBox,
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: SBSpacing.sm,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: borderRadius,
              ),
              child: Text(
                countLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
