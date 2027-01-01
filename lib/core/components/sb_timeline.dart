import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One entry of an [SbTimeline]: a bold [title], optional [description] and
/// [time], whether it is [isCompleted] (fills its node and turns the
/// connecting line primary) and whether it is [isLast] (omits the line
/// below).
class SbTimelineItem {
  /// Entry headline.
  final String title;

  /// Optional supporting copy under the title.
  final String? description;

  /// Optional timestamp shown at the trailing edge of the title row.
  final String? time;

  /// Whether the entry is completed; defaults to false.
  final bool isCompleted;

  /// Whether this is the last entry, hiding its connector; defaults to
  /// false.
  final bool isLast;

  const SbTimelineItem({
    required this.title,
    this.description,
    this.time,
    this.isCompleted = false,
    this.isLast = false,
  });
}

/// A static vertical timeline: [items] render as rows with a 16 px node
/// (primary fill when completed, outlined surface otherwise) and a 2 px
/// connecting line (primary when the entry is completed, else outline
/// variant) stretching to the next row for all but the last item.
///
/// Each row shows its title in w600 title-small, its optional time above on
/// the right in muted label-small, and its optional description below. The
/// list shrink-wraps and never scrolls so it nests inside existing scroll
/// views, and each row is announced to screen readers as one label joining
/// title, time, description and "Completed" when done, with the visuals
/// excluded.
class SbTimeline extends StatelessWidget {
  /// The timeline entries, top to bottom.
  final List<SbTimelineItem> items;

  const SbTimeline({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isCompleted = item.isCompleted;
        final label = [
          item.title,
          if (item.time != null) item.time!,
          if (item.description != null) item.description!,
          if (item.isCompleted) 'Completed',
        ].join('. ');

        return Semantics(
          container: true,
          label: label,
          excludeSemantics: true,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? colorScheme.primary
                            : colorScheme.surface,
                        border: Border.all(
                          color: isCompleted
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                          width: 2,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (!item.isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: isCompleted
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: SBSpacing.md),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: SBSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                            if (item.time != null) ...[
                              const SizedBox(width: SBSpacing.sm),
                              Text(
                                item.time!,
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (item.description != null) ...[
                          const SizedBox(height: SBSpacing.xxs),
                          Text(
                            item.description!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
