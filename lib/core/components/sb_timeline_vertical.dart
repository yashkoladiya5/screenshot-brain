import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One entry of a [SbTimelineVertical]: a time, a title, an optional
/// description and an optional icon.
class SbTimelineEvent {
  /// The time label shown in the left column (e.g. `14:32` or `Mar 5`).
  final String time;

  /// The event's headline.
  final String title;

  /// Optional supporting copy under the title.
  final String? description;

  /// Optional icon painted inside the timeline dot; defaults to a plain
  /// circle when null.
  final IconData? icon;

  /// The dot's tint (border, icon and 10% fill); defaults to
  /// `colorScheme.primary`.
  final Color? iconColor;

  const SbTimelineEvent({
    required this.time,
    required this.title,
    this.description,
    this.icon,
    this.iconColor,
  });
}

/// A vertical timeline: each [SbTimelineEvent] renders as a row with the
/// time on the left, an icon dot joined to the next row by a connector
/// line, and the title/description on the right.
///
/// The list is non-scrollable and shrinks to its content (embed it in an
/// already scrollable parent), and each row is announced to screen readers
/// as "time. title. description".
class SbTimelineVertical extends StatelessWidget {
  /// The events to render, top to bottom.
  final List<SbTimelineEvent> events;

  const SbTimelineVertical({super.key, required this.events});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        final isLast = index == events.length - 1;
        final dotColor = event.iconColor ?? colorScheme.primary;

        return Semantics(
          container: true,
          label: [event.time, event.title, ?event.description].join('. '),
          excludeSemantics: true,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Time column
                SizedBox(
                  width: 60,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      event.time,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.2),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ),
                const SizedBox(width: SBSpacing.md),
                // Line & Dot column
                Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: dotColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                        border: Border.all(color: dotColor, width: 2),
                      ),
                      child: Center(
                        child: Icon(
                          event.icon ?? Icons.circle,
                          size: 16,
                          color: dotColor,
                        ),
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.5,
                          ),
                          margin: const EdgeInsets.symmetric(vertical: 4),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: SBSpacing.md),
                // Content column
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: isLast ? 0 : SBSpacing.xl,
                      top: 6.0, // align with center of circle
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          event.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (event.description != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            event.description!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.4,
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
