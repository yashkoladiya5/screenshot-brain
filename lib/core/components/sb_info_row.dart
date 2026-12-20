import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
  final bool isDestructiveValue;

  /// Maximum lines for the value before ellipsis; label wraps freely.
  final int maxValueLines;

  /// Optional copy affordance rendered after the value, e.g. for tokens or
  /// account numbers.
  final VoidCallback? onCopy;

  const SbInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.labelStyle,
    this.valueStyle,
    this.isDestructiveValue = false,
    this.maxValueLines = 3,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // Text asserts when maxLines is not positive; a dense layout can compute
    // zero from an available-height division.
    final effectiveMaxLines = maxValueLines < 1 ? 1 : maxValueLines;

    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SBSpacing.xs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    labelStyle ??
                    theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.2),
              ),
            ),
            const SizedBox(width: SBSpacing.md),
            Expanded(
              flex: 3,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      maxLines: effectiveMaxLines,
                      overflow: TextOverflow.ellipsis,
                      textScaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.2),
                      style:
                          valueStyle ??
                          theme.textTheme.bodyMedium?.copyWith(
                            color: isDestructiveValue
                                ? colorScheme.error
                                : colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                  if (onCopy != null) ...[
                    const SizedBox(width: SBSpacing.xs),
                    IconButton(
                      tooltip: 'Copy $label',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: SBSizes.minTouchTarget,
                        minHeight: SBSizes.minTouchTarget,
                      ),
                      onPressed: onCopy,
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: SBSizes.iconSm,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
