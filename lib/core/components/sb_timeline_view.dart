import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One event of an [SbTimelineView]: a [title], a [time] shown in the left
/// gutter, an optional [description], and an optional [icon] and accent
/// [color] for its node.
class SbTimelineEvent {
  /// Event headline shown in bold.
  final String title;

  /// Time label shown right-aligned in the left gutter.
  final String time;

  /// Optional supporting copy under the title.
  final String? description;

  /// Optional icon shown inside the node; a small dot is drawn when null.
  final IconData? icon;

  /// Accent color of the node, its fill and border; defaults to
  /// [SbTimelineView.defaultColor].
  final Color? color;

  const SbTimelineEvent({
    required this.title,
    required this.time,
    this.description,
    this.icon,
    this.color,
  });
}

/// A time-gutter timeline: [events] stack vertically with each time in a 60
/// px left gutter (bold, right-aligned, muted), a 32 px node in the centre
/// — [SbTimelineEvent.icon] or an 8 px dot, filled with 15% of the event
/// color and a 2 px border — and a thin connector line between events.
///
/// The content column shows the bold title and optional description. With
/// [isAnimated] true each row plays a staggered 400 ms + index x 150 ms
/// ease-out-quart entrance, sliding in 50 px from the right while fading;
/// false renders rows statically. The list shrink-wraps and never scrolls.
/// Event colors default to [defaultColor] or the theme's primary.
class SbTimelineView extends StatelessWidget {
  /// The events, top to bottom.
  final List<SbTimelineEvent> events;

  /// Fallback accent for events without a color; defaults to the theme's
  /// primary.
  final Color? defaultColor;

  /// Whether the staggered entrance animation plays; defaults to true.
  final bool isAnimated;

  const SbTimelineView({
    super.key,
    required this.events,
    this.defaultColor,
    this.isAnimated = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    final fallbackColor = defaultColor ?? colorScheme.primary;

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        final isLast = index == events.length - 1;
        final eventColor = event.color ?? fallbackColor;
        
        Widget child = IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left side: Time
              SizedBox(
                width: 60,
                child: Padding(
                  padding: const EdgeInsets.only(top: SBSpacing.sm, right: SBSpacing.md),
                  child: Text(
                    event.time,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ),
              
              // Center: Line and Node
              Column(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: eventColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: eventColor,
                        width: 2.0,
                      ),
                    ),
                    child: event.icon != null
                        ? Icon(
                            event.icon,
                            size: 16,
                            color: eventColor,
                          )
                        : Center(
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: eventColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                        margin: const EdgeInsets.symmetric(vertical: 4.0),
                      ),
                    ),
                ],
              ),
              
              // Right side: Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: SBSpacing.md,
                    bottom: SBSpacing.xl, // Space between events
                    top: SBSpacing.sm, // Align with node center
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      if (event.description != null) ...[
                        const SizedBox(height: SBSpacing.xs),
                        Text(
                          event.description!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ]
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

        if (isAnimated) {
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: 400 + (index * 150)), // Staggered
            curve: Curves.easeOutQuart,
            builder: (context, value, wrappedChild) {
              return Transform.translate(
                offset: Offset(50 * (1 - value), 0),
                child: Opacity(
                  opacity: value,
                  child: wrappedChild,
                ),
              );
            },
            child: child,
          );
        }

        return child;
      },
    );
  }
}
