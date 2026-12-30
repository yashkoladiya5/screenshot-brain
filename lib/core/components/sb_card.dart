import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// The app's standard content card: a rounded [SBRadius.xl] container with
/// [SBSpacing.lg] padding, an optional faint [outlined] border (on by
/// default) and an optional soft [elevated] shadow.
///
/// Wiring [onTap] or [onLongPress] makes the card an InkWell button;
/// [semanticLabel] then replaces the card's text in the announcement (the
/// text subtree is excluded), and [semanticButton] can force or suppress
/// the button role. [minHeight] is clamped to zero when negative or
/// non-finite. Colors default to the theme's surface container.
class SbCard extends StatelessWidget {
  /// The card content.
  final Widget child;

  /// Tap handler; makes the card an interactive button.
  final VoidCallback? onTap;

  /// Long-press handler; also makes the card interactive.
  final VoidCallback? onLongPress;

  /// Inner padding; defaults to [SBSpacing.lg] all round.
  final EdgeInsetsGeometry? padding;

  /// Space around the card; defaults to zero.
  final EdgeInsetsGeometry? margin;

  /// Minimum height of the card; negative or non-finite values are ignored.
  final double? minHeight;

  /// Fill color; defaults to the theme's surface container.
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
