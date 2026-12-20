import 'package:flutter/material.dart';
import '../design/tokens.dart';
import 'sb_card.dart';

class SbStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? color;
  final VoidCallback? onTap;

  /// Optional caption under the value, e.g. "vs last week".
  final String? caption;

  /// Optional trend shown next to the value: positive shows an up arrow in
  /// the success tone, negative a down arrow in the error tone.
  final double? trendPercent;

  /// Dense variant for 3-4 across layouts: smaller icon, value and gaps.
  final bool compact;

  const SbStatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.color,
    this.onTap,
    this.caption,
    this.trendPercent,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accentColor = color ?? colorScheme.primary;

    final padding = EdgeInsets.all(compact ? SBSpacing.md : SBSpacing.lg);
    final radius = BorderRadius.circular(compact ? SBRadius.sm : SBRadius.md);
    // A NaN trend (from a division by zero in the metrics layer) used to be
    // classified as negative and rendered "down NaN percent".
    final trend = trendPercent != null && trendPercent!.isFinite
        ? trendPercent
        : null;
    final trendPositive = trend != null && trend > 0;
    final trendFlat = trend != null && trend == 0;
    final trendColor = trendFlat
        ? colorScheme.onSurfaceVariant
        : trendPositive
        ? colorScheme.tertiary
        : colorScheme.error;
    final trendIcon = trendFlat
        ? Icons.trending_flat_rounded
        : trendPositive
        ? Icons.trending_up_rounded
        : Icons.trending_down_rounded;

    return Semantics(
      container: true,
      // The inner SbCard's semantics are excluded below, so the tappable role
      // and its action have to be declared here or a tapped stat reads as a
      // button with no way to activate it.
      button: onTap != null,
      onTap: onTap,
      label: [
        '$label: $value',
        ?caption,
        if (trend != null)
          trendFlat
              ? 'unchanged'
              : '${trendPositive ? 'up' : 'down'} '
                    '${trend.abs().toStringAsFixed(0)} percent',
      ].join('. '),
      child: ExcludeSemantics(
        child: SbCard(
          onTap: onTap,
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(compact ? SBSpacing.xs : SBSpacing.sm),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: radius,
                ),
                child: Icon(
                  icon,
                  color: accentColor,
                  size: compact ? SBSizes.iconMd : SBSizes.iconXl,
                ),
              ),
              SizedBox(height: compact ? SBSpacing.sm : SBSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        value,
                        maxLines: 1,
                        style:
                            (compact
                                    ? textTheme.titleLarge
                                    : textTheme.displaySmall)
                                ?.copyWith(
                                  color: colorScheme.onSurface,
                                  fontWeight: SBTypography.weightBold,
                                ),
                      ),
                    ),
                  ),
                  if (trend != null) ...[
                    const SizedBox(width: SBSpacing.xs),
                    Icon(trendIcon, size: SBSizes.iconSm, color: trendColor),
                    Text(
                      trendFlat ? '—' : '${trend.abs().toStringAsFixed(0)}%',
                      style: textTheme.labelSmall?.copyWith(color: trendColor),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: SBSpacing.xxs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.2),
              ),
              if (caption != null) ...[
                const SizedBox(height: SBSpacing.xxs),
                Text(
                  caption!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Formats a stat value one place so every stat card shows the same
/// precision: whole numbers stay whole, fractions keep up to two decimals.
///
/// The epsilon is the rounding guard: anything within half a cent of a whole
/// number is displayed as that whole number, so `$4.999` reads `5` instead of
/// `5.00` while `$4.94` still reads `4.94`.
const double _formatRoundingEpsilon = 0.005;

String formatStatValue(num value) {
  if (value.isNaN || value.isInfinite) return '–';
  final rounded = value.roundToDouble();
  if ((value - rounded).abs() < _formatRoundingEpsilon) {
    return rounded.toInt().toString();
  }
  return value.toStringAsFixed(2);
}
