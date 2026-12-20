import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbTag extends StatelessWidget {
  final String label;
  final Color? color;
  final VoidCallback? onDeleted;
  final IconData? icon;

  /// Maximum width before the label ellipsizes; keeps long tags from pushing
  /// the surrounding row off-screen.
  final double? maxWidth;

  const SbTag({
    super.key,
    required this.label,
    this.color,
    this.onDeleted,
    this.icon,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final tagColor = color ?? colorScheme.secondaryContainer;
    final onTagColor =
        ThemeData.estimateBrightnessForColor(tagColor) == Brightness.dark
        ? Colors.white
        : colorScheme.onSecondaryContainer;

    // A negative width would assert inside BoxConstraints; treat it as an
    // empty bound so a responsive caller degrades instead of crashing.
    final width = maxWidth == null ? null : (maxWidth! < 0 ? 0.0 : maxWidth);
    return Semantics(
      label: onDeleted == null ? label : '$label, remove',
      child: Container(
        constraints: width == null ? null : BoxConstraints(maxWidth: width),
        padding: const EdgeInsets.symmetric(
          horizontal: SBSpacing.sm,
          vertical: SBSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: tagColor,
          borderRadius: BorderRadius.circular(SBRadius.sm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: SBSizes.iconSm, color: onTagColor),
              const SizedBox(width: SBSpacing.xxs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: onTagColor,
                  fontWeight: FontWeight.w500,
                ),
                // Same pill-height contract as SbBadge: clamp so a large
                // scale factor cannot outgrow the tag container.
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.2),
              ),
            ),
            if (onDeleted != null) ...[
              const SizedBox(width: SBSpacing.xxs),
              Semantics(
                button: true,
                label: 'Remove $label',
                onTap: onDeleted,
                excludeSemantics: true,
                child: InkWell(
                  onTap: onDeleted,
                  borderRadius: BorderRadius.circular(SBRadius.full),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.close_rounded,
                      size: SBSizes.iconSm,
                      color: onTagColor.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
