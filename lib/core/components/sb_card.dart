import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? minHeight;
  final Color? color;

  /// Draws a faint 1px outline. On by default for surface cards; turn it off
  /// for cards that already sit on a contrasting tint.
  final bool outlined;

  /// Draws a soft ambient shadow to separate the card from the background.
  final bool elevated;

  /// Optional screen-reader description for the whole card. When omitted the
  /// card's text children are announced normally.
  final String? semanticLabel;

  /// Marks the card as an actionable button for assistive technology even
  /// when only [onLongPress] is wired (InkWell alone announces a button only
  /// for a tap handler).
  final bool? semanticButton;

  const SbCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding,
    this.margin,
    this.minHeight,
    this.color,
    this.outlined = true,
    this.elevated = false,
    this.semanticLabel,
    this.semanticButton,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final safeMinHeight = minHeight != null && minHeight!.isFinite
        ? (minHeight! < 0 ? 0.0 : minHeight)
        : null;
    final Widget card = Container(
      constraints: safeMinHeight != null
          ? BoxConstraints(minHeight: safeMinHeight)
          : null,
      padding: padding ?? const EdgeInsets.all(SBSpacing.lg),
      decoration: BoxDecoration(
        color: color ?? colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(SBRadius.xl),
        border: outlined
            ? Border.all(color: colorScheme.outlineVariant, width: 1)
            : null,
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: colorScheme.shadow.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: child,
    );

    final marginPadding = margin ?? EdgeInsets.zero;

    if (onTap != null || onLongPress != null) {
      final interactive = Semantics(
        container: true,
        button: semanticButton ?? true,
        label: semanticLabel,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(SBRadius.xl),
            child: ExcludeSemantics(
              excluding: semanticLabel != null,
              child: card,
            ),
          ),
        ),
      );
      return Padding(padding: marginPadding, child: interactive);
    }

    final staticCard = semanticLabel == null
        ? card
        : Semantics(
            container: true,
            label: semanticLabel,
            child: ExcludeSemantics(child: card),
          );
    return Padding(padding: marginPadding, child: staticCard);
  }
}

class SbCardHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final IconData? leadingIcon;
  final Color? leadingColor;

  /// Shrinks the leading icon badge and gaps for headers inside dense
  /// list tiles and the compact dashboard cards.
  final bool compact;

  const SbCardHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leadingIcon,
    this.leadingColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final scheme = theme.colorScheme;
    final primaryColor = scheme.primary;
    final accent = leadingColor ?? primaryColor;
    // Same clamp SbSectionHeader applies: a 2x accessibility scale factor
    // pushed the header title out of dense list tiles before ellipsis could
    // catch it.
    final textScaler = MediaQuery.textScalerOf(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leadingIcon != null) ...[
          Container(
            padding: EdgeInsets.all(compact ? SBSpacing.xs : SBSpacing.sm),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(
                compact ? SBRadius.xs : SBRadius.sm,
              ),
            ),
            child: Icon(
              leadingIcon,
              color: accent,
              size: compact ? SBSizes.iconSm : SBSizes.iconMd,
            ),
          ),
          SizedBox(width: compact ? SBSpacing.sm : SBSpacing.md),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: compact ? textTheme.titleSmall : textTheme.titleMedium,
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  textScaler: textScaler.clamp(maxScaleFactor: 1.4),
                ),
              ),
              if (subtitle != null && subtitle!.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: SBSpacing.xxs),
                  child: Text(
                    subtitle!,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    textScaler: textScaler.clamp(maxScaleFactor: 1.3),
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: SBSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}
