import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbRadioListItem<T> extends StatelessWidget {
  final String title;
  final String? subtitle;
  final T value;
  final T groupValue;
  final ValueChanged<T?> onChanged;
  final bool isDense;

  /// Optional trailing widget after the title block.
  final Widget? trailing;

  /// Disables the row.
  final bool enabled;

  /// Optional screen-reader label; title/subtitle are used when omitted.
  final String? semanticLabel;

  const SbRadioListItem({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.isDense = false,
    this.trailing,
    this.enabled = true,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isSelected = value == groupValue;
    final trimmedSubtitle = subtitle?.trim();
    final hasSubtitle = trimmedSubtitle != null && trimmedSubtitle.isNotEmpty;

    final baseLabel = semanticLabel ?? title.trim();
    return Semantics(
      container: true,
      checked: isSelected,
      inMutuallyExclusiveGroup: true,
      enabled: enabled,
      label: hasSubtitle ? '$baseLabel. $trimmedSubtitle' : baseLabel,
      onTap: enabled ? () => onChanged(value) : null,
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? () => onChanged(value) : null,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: SBSpacing.md,
            vertical: isDense ? SBSpacing.sm : SBSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // The radio + label group used to be a shrink-wrapped Row
              // holding an Expanded label. A min-size Row gives its
              // non-flex children unbounded width, so that Expanded always
              // asserted during layout. Expanding the group gives the label
              // a bounded width while trailing widgets keep their space.
              Expanded(
                child: ExcludeSemantics(
                child: Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: IgnorePointer(
                        // The row owns the tap gesture; leaving the Radio live let
                        // a tap on the dot fire onChanged a second time.
                        child: RadioGroup<T>(
                          groupValue: groupValue,
                          onChanged: enabled ? onChanged : (T? _) {},
                          child: Radio<T>(
                            value: value,
                            activeColor: colorScheme.primary,
                            fillColor: WidgetStateProperty.resolveWith((
                              states,
                            ) {
                              if (states.contains(WidgetState.selected)) {
                                return colorScheme.primary;
                              }
                              return colorScheme.outlineVariant;
                            }),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: SBSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.onSurface,
                            ),
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 1.3),
                          ),
                          if (hasSubtitle) ...[
                            const SizedBox(height: SBSpacing.xxs),
                            Text(
                              trimmedSubtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              textScaler: MediaQuery.textScalerOf(
                                context,
                              ).clamp(maxScaleFactor: 1.2),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: SBSpacing.sm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
