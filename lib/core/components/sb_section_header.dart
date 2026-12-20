import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A section title row used across the dashboards.
///
/// Behaviour:
/// * An optional [subtitle] renders under the title in the muted body tone
///   for context ("Last 7 days", "12 items").
/// * [trailing] is a custom widget slot that takes precedence over the
///   [actionLabel] text button, so screens can swap in an icon button or a
///   badge without a second header widget.
/// * Long titles ellipsize instead of overflowing on narrow phones, and the
///   title block is [Expanded] so the action always stays reachable.
class SbSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final Widget? leading;
  final EdgeInsetsGeometry? padding;

  const SbSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.trailing,
    this.leading,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final textScaler = MediaQuery.textScalerOf(context);
    final actionButton = (actionLabel != null && onAction != null)
        ? TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: SBSpacing.md),
              // Keep the visual text compact but the touch target accessible:
              // a zero-height minimumSize made the action a ~20px strip.
              minimumSize: const Size(0, SBSizes.minTouchTarget),
              tapTargetSize: MaterialTapTargetSize.padded,
              visualDensity: VisualDensity.compact,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel!,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: SBTypography.weightSemibold,
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: SBSizes.iconSm),
              ],
            ),
          )
        : null;
    final trailingWidget = trailing ?? actionButton;

    final titleBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: textTheme.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textScaler: textScaler.clamp(maxScaleFactor: 1.4),
          ),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: SBSpacing.xxs),
          Text(
            subtitle!,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textScaler: textScaler.clamp(maxScaleFactor: 1.3),
          ),
        ],
      ],
    );

    return Padding(
      padding: padding ?? EdgeInsets.zero,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: SBSpacing.sm),
          ],
          Expanded(child: titleBlock),
          if (trailingWidget != null) ...[
            const SizedBox(width: SBSpacing.sm),
            trailingWidget,
          ],
        ],
      ),
    );
  }
}

/// Common section header presets used across the dashboards, built on
/// [SbSectionHeader] so the spacing and type scale stay identical.
class SbSectionPresets {
  SbSectionPresets._();

  /// A "See all" style header for a carousel or list preview.
  ///
  /// [padding] is forwarded to [SbSectionHeader] so presets can match the
  /// surrounding screen padding instead of every caller wrapping the result
  /// in its own [Padding].
  static Widget seeAll({
    Key? key,
    required String title,
    String? subtitle,
    required VoidCallback onSeeAll,
    EdgeInsetsGeometry? padding,
  }) {
    return SbSectionHeader(
      key: key,
      title: title,
      subtitle: subtitle,
      actionLabel: 'See all',
      onAction: onSeeAll,
      padding: padding,
    );
  }
}
