import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A compact inline alert: an optional [icon], a [title], optional
/// [description] and an optional close button, tinted with [color].
///
/// The foreground is chosen for contrast against [color] (white on dark
/// containers), and the whole alert is announced to screen readers as a live
/// region labelled "title. description" (or [semanticLabel] when given).
class SbAlert extends StatelessWidget {
  /// Bold headline of the alert.
  final String title;

  /// Optional supporting copy under the title.
  final String? description;

  /// Optional leading icon tinted with [color].
  final IconData? icon;

  /// Tint for the border, icon and background wash; defaults to the
  /// theme's primary container.
  final Color? color;

  /// Shows a dismiss button that invokes this callback; hidden when null.
  final VoidCallback? onClose;

  /// Optional screen-reader label; defaults to the title and description.
  final String? semanticLabel;

  const SbAlert({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.color,
    this.onClose,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final alertColor = color ?? colorScheme.primaryContainer;
    // Pick a foreground that contrasts with the container instead of always
    // using onSurface: a caller-supplied dark/coloured alert used to render
    // unreadable title text.
    final onAlertColor =
        ThemeData.estimateBrightnessForColor(alertColor) == Brightness.dark
        ? Colors.white
        : colorScheme.onSurface;
    final announcement =
        semanticLabel ?? (description == null ? title : '$title. $description');

    return Semantics(
      container: true,
      liveRegion: true,
      label: announcement,
      // The label already contains the title/description; without this the
      // screen reader announced both the label and the text children.
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(SBSpacing.md),
        decoration: BoxDecoration(
          color: alertColor.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(SBRadius.md),
          border: Border.all(color: alertColor, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, color: alertColor, size: SBSizes.iconMd),
              const SizedBox(width: SBSpacing.sm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: onAlertColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (description != null) ...[
                    const SizedBox(height: SBSpacing.xxs),
                    Text(
                      description!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onAlertColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onClose != null)
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onClose,
                icon: Icon(
                  Icons.close_rounded,
                  size: SBSizes.iconSm,
                  color: onAlertColor.withValues(alpha: 0.7),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: SBSizes.minTouchTarget,
                  minHeight: SBSizes.minTouchTarget,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
