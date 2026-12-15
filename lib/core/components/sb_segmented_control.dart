import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbSegmentedControl extends StatelessWidget {
  final List<String> segments;
  final int selectedIndex;
  final ValueChanged<int> onSegmentChanged;

  /// Accessibility label for the group as a whole.
  final String? semanticLabel;

  /// Ignores taps and dims every segment.
  final bool enabled;

  const SbSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onSegmentChanged,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final boundedIndex = segments.isEmpty
        ? 0
        : selectedIndex.clamp(0, segments.length - 1);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      container: true,
      label: semanticLabel ?? 'Segmented control',
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Container(
          padding: const EdgeInsets.all(SBSpacing.xxs),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(SBRadius.lg),
          ),
          child: Row(
            // Segments are Expanded; a min-size Row would assert whenever
            // the control is placed under unbounded width.
            mainAxisSize: MainAxisSize.max,
            children: List.generate(segments.length, (index) {
              final isSelected = boundedIndex == index;

              return Expanded(
                child: Semantics(
                  selected: isSelected,
                  button: true,
                  enabled: enabled,
                  label: segments[index],
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: enabled ? () => onSegmentChanged(index) : null,
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      constraints: const BoxConstraints(
                        minHeight: SBSizes.minTouchTarget,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: SBSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colorScheme.surface
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(SBRadius.md),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: colorScheme.shadow.withValues(
                                    alpha: 0.05,
                                  ),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [],
                      ),
                      child: Text(
                        segments[index],
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: isSelected
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
