import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A collapsible panel: a tappable [header] row with a chevron that turns
/// as the [body] expands or collapses over 300 ms (instantly under reduced
/// motion).
///
/// [initiallyExpanded] sets the starting state and is re-applied (without
/// animation) when the widget is rebuilt with a different value; every tap
/// reports the new expanded state via [onExpansionChanged].
class SbCollapsiblePanel extends StatefulWidget {
  /// The always-visible tappable row at the top.
  final Widget header;

  /// The content revealed when expanded.
  final Widget body;

  /// Whether the panel starts expanded; defaults to false.
  final bool initiallyExpanded;

  /// Called with the new expanded state after each tap.
  final ValueChanged<bool>? onExpansionChanged;

  const SbCollapsiblePanel({
    super.key,
    required this.header,
    required this.body,
    this.initiallyExpanded = false,
    this.onExpansionChanged,
  });

  @override
  State<SbCollapsiblePanel> createState() => _SbCollapsiblePanelState();
}

class _SbCollapsiblePanelState extends State<SbCollapsiblePanel>
    with SingleTickerProviderStateMixin {
  late bool _isExpanded;
  late AnimationController _controller;
  late Animation<double> _heightFactor;
  late Animation<double> _iconTurns;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _heightFactor = _controller.drive(CurveTween(curve: Curves.easeOutCubic));
    _iconTurns = _controller.drive(
      Tween<double>(
        begin: 0.0,
        end: 0.5,
      ).chain(CurveTween(curve: Curves.easeIn)),
    );

    if (_isExpanded) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant SbCollapsiblePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initiallyExpanded != oldWidget.initiallyExpanded) {
      _isExpanded = widget.initiallyExpanded;
      _controller.value = _isExpanded ? 1.0 : 0.0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_reduceMotion) {
        _controller.value = _isExpanded ? 1.0 : 0.0;
      } else if (_isExpanded) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
    widget.onExpansionChanged?.call(_isExpanded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(SBRadius.md),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            button: true,
            expanded: _isExpanded,
            onTap: _handleTap,
            child: InkWell(
              onTap: _handleTap,
              borderRadius: BorderRadius.circular(SBRadius.md),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SBSpacing.lg,
                  vertical: SBSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(child: widget.header),
                    RotationTransition(
                      turns: _iconTurns,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Collapsed content is zero-height but still in the tree; without
          // this, keyboard and screen-reader focus could enter invisible
          // body controls.
          IgnorePointer(
            ignoring: !_isExpanded,
            child: ExcludeSemantics(
              excluding: !_isExpanded,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: _heightFactor.value,
                      child: child,
                    ),
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(
                    left: SBSpacing.lg,
                    right: SBSpacing.lg,
                    bottom: SBSpacing.lg,
                  ),
                  child: widget.body,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
