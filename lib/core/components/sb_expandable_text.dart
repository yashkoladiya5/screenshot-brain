import 'package:flutter/material.dart';

class SbExpandableText extends StatefulWidget {
  final String text;
  final int maxLines;
  final TextStyle? style;
  final String expandText;
  final String collapseText;

  /// Optional callback fired after the expanded state changes, e.g. to
  /// scroll the newly revealed content into view.
  final ValueChanged<bool>? onExpandedChanged;

  const SbExpandableText({
    super.key,
    required this.text,
    this.maxLines = 3,
    this.style,
    this.expandText = 'Read More',
    this.collapseText = 'Show Less',
    this.onExpandedChanged,
  });

  @override
  State<SbExpandableText> createState() => _SbExpandableTextState();
}

class _SbExpandableTextState extends State<SbExpandableText> {
  bool _isExpanded = false;

  @override
  void didUpdateWidget(SbExpandableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new body of text is a new reading context; inheriting the previous
    // "expanded" flag left unrelated copy fully open and off-screen.
    if (widget.text != oldWidget.text && _isExpanded) {
      setState(() => _isExpanded = false);
    }
  }

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
    widget.onExpandedChanged?.call(_isExpanded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final defaultStyle =
        widget.style ?? theme.textTheme.bodyMedium ?? const TextStyle();
    final linkStyle = defaultStyle.copyWith(
      color: colorScheme.primary,
      fontWeight: FontWeight.bold,
    );
    final lineLimit = widget.maxLines < 1 ? 1 : widget.maxLines;

    return LayoutBuilder(
      builder: (context, size) {
        // Build a TextSpan to see if it exceeds maxLines. The painter must use
        // the ambient text scale and direction: a hardcoded LTR painter at 1x
        // decided "it fits" for RTL copy or large accessibility fonts, so the
        // expand affordance disappeared and the text clipped instead.
        final span = TextSpan(text: widget.text, style: defaultStyle);
        final tp = TextPainter(
          text: span,
          maxLines: lineLimit,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: size.maxWidth);
        final didExceed = tp.didExceedMaxLines;
        tp.dispose();

        if (!didExceed) {
          return Text(widget.text, style: defaultStyle);
        }

        final actionLabel = _isExpanded
            ? widget.collapseText
            : widget.expandText;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.text,
              style: defaultStyle,
              maxLines: _isExpanded ? null : lineLimit,
              overflow: _isExpanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context).clamp(
                maxScaleFactor: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Semantics(
              button: true,
              expanded: _isExpanded,
              label: actionLabel,
              onTap: _toggleExpanded,
              excludeSemantics: true,
              child: InkWell(
                onTap: _toggleExpanded,
                borderRadius: BorderRadius.circular(4),
                // A bare 16px text link was below the 44px touch target
                // minimum; give the row a full-height tappable area.
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 44,
                    minWidth: 44,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(actionLabel, style: linkStyle),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
