import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A custom expansion tile: a tappable header row with a two-line [title],
/// optional [subtitle] and [leading], and a chevron that rotates half a turn
/// when expanded, revealing [children] through an [AnimatedCrossFade].
///
/// The title turns primary and the chevron rotates over
/// [SBAnimations.normal] (instant under reduced motion). Changing
/// [initiallyExpanded] re-applies the state so a parent can collapse all
/// sections. The row is announced to screen readers as a button with its
/// expanded state and label "title. subtitle". Title and subtitle clamp to
/// two lines with ellipsis and capped text scales (1.3 / 1.2).
class SbExpansionTile extends StatefulWidget {
  /// The section headline.
  final String title;

  /// Optional supporting line under the title; blank values are ignored.
  final String? subtitle;

  /// Optional widget shown before the title.
  final Widget? leading;

  /// The content revealed when expanded.
  final List<Widget> children;

  /// Whether the tile starts expanded; defaults to false.
  final bool initiallyExpanded;

  /// Notifies the owner when the tile is expanded or collapsed.
  final ValueChanged<bool>? onExpansionChanged;

  const SbExpansionTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.children = const <Widget>[],
    this.initiallyExpanded = false,
    this.onExpansionChanged,
  });

  @override
  State<SbExpansionTile> createState() => _SbExpansionTileState();
}

class _SbExpansionTileState extends State<SbExpansionTile> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant SbExpansionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A parent that resets the section (e.g. "Collapse all") updates
    // initiallyExpanded; the old state ignored it after the first build.
    if (widget.initiallyExpanded != oldWidget.initiallyExpanded) {
      _isExpanded = widget.initiallyExpanded;
    }
  }

  void _handleTap() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
    widget.onExpansionChanged?.call(_isExpanded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final duration = SBAnimations.respectReducedMotion(
      context,
      SBAnimations.normal,
    );
    final trimmedSubtitle = widget.subtitle?.trim();
    final hasSubtitle = trimmedSubtitle != null && trimmedSubtitle.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            expanded: _isExpanded,
            label: hasSubtitle
                ? '${widget.title.trim()}. $trimmedSubtitle'
                : widget.title.trim(),
            // Excluding the visual row also drops its tap action.
            onTap: _handleTap,
            excludeSemantics: true,
            child: InkWell(
              onTap: _handleTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SBSpacing.md,
                  vertical: SBSpacing.md,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (widget.leading != null) ...[
                      widget.leading!,
                      const SizedBox(width: SBSpacing.md),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: _isExpanded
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
                    const SizedBox(width: SBSpacing.sm),
                    AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0.0,
                      duration: duration,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: _isExpanded
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.only(
                left: SBSpacing.md,
                right: SBSpacing.md,
                bottom: SBSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: widget.children,
              ),
            ),
            crossFadeState: _isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: duration,
          ),
        ],
      ),
    );
  }
}
