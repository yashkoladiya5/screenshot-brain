import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbExpandingSearchBar extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final double maxWidth;
  final double collapsedWidth;

  const SbExpandingSearchBar({
    super.key,
    required this.controller,
    this.hintText = 'Search...',
    this.onChanged,
    this.onClear,
    this.maxWidth = 300.0,
    this.collapsedWidth = 48.0,
  });

  @override
  State<SbExpandingSearchBar> createState() => _SbExpandingSearchBarState();
}

class _SbExpandingSearchBarState extends State<SbExpandingSearchBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _widthAnimation;
  bool _isExpanded = false;
  bool _reduceMotion = false;
  final FocusNode _focusNode = FocusNode();

  static double _safeWidth(double value, double fallback) =>
      value.isFinite && value > 0 ? value : fallback;

  double get _collapsed => _safeWidth(widget.collapsedWidth, 48.0);

  double get _expanded {
    final collapsed = _collapsed;
    final maxWidth = _safeWidth(widget.maxWidth, 300.0);
    return maxWidth < collapsed ? collapsed : maxWidth;
  }

  void _rebuildTween() {
    _widthAnimation = Tween<double>(begin: _collapsed, end: _expanded).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _rebuildTween();

    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && widget.controller.text.isEmpty) {
        _collapse();
      }
    });
  }

  @override
  void didUpdateWidget(SbExpandingSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.maxWidth != oldWidget.maxWidth ||
        widget.collapsedWidth != oldWidget.collapsedWidth) {
      // The tween captured the original widths at init; a responsive parent
      // that shrank the bar kept animating to the stale target.
      _rebuildTween();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  void _expand() {
    setState(() {
      _isExpanded = true;
    });
    // Reduced motion pops the bar open without the width tween.
    if (_reduceMotion) {
      _animationController.value = 1.0;
    } else {
      _animationController.forward();
    }
    _focusNode.requestFocus();
  }

  void _collapse() {
    setState(() {
      _isExpanded = false;
    });
    if (_reduceMotion) {
      _animationController.value = 0.0;
    } else {
      _animationController.reverse();
    }
    _focusNode.unfocus();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AnimatedBuilder(
      // Rebuild when the controller text changes too: the clear affordance
      // used to appear only after the parent happened to rebuild.
      animation: Listenable.merge([_widthAnimation, widget.controller]),
      builder: (context, child) {
        return Container(
          width: _widthAnimation.value,
          height: _collapsed,
          decoration: BoxDecoration(
            color: _isExpanded ? colorScheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(SBRadius.full),
            // The 1px border deflates the row by 2px; applying it while the
            // bar is still at its collapsed 48px width squeezed the icon and
            // overflowed the row. Only draw it once there is room.
            border: _isExpanded && _widthAnimation.value > _collapsed + 2
                ? Border.all(color: colorScheme.outlineVariant)
                : null,
            boxShadow: _isExpanded
                ? [
                    BoxShadow(
                      color: colorScheme.shadow.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                button: !_isExpanded,
                enabled: !_isExpanded,
                label: 'Open search',
                onTap: _isExpanded ? null : _expand,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: _isExpanded ? null : _expand,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: widget.collapsedWidth,
                    height: _collapsed,
                    decoration: BoxDecoration(
                      color: _isExpanded
                          ? Colors.transparent
                          : colorScheme.surfaceContainerHighest.withValues(
                              alpha: 0.5,
                            ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.search_rounded,
                      color: _isExpanded
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                      size: 24,
                    ),
                  ),
                ),
              ),
              if (_widthAnimation.value > _collapsed + 20)
                Expanded(
                  child: Opacity(
                    opacity:
                        ((_widthAnimation.value - _collapsed) /
                                (_expanded - _collapsed))
                            .clamp(0.0, 1.0),
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      onChanged: widget.onChanged,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: widget.hintText,
                        border: InputBorder.none,
                        hintStyle: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_isExpanded && widget.controller.text.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  color: colorScheme.onSurfaceVariant,
                  tooltip: 'Clear search',
                  // The default 48px padded button plus the 1px border on
                  // each side overflowed the row by 2px once text appeared;
                  // a tight 40px hit area keeps the row inside its border.
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 40,
                    height: 40,
                  ),
                  onPressed: () {
                    widget.controller.clear();
                    widget.onClear?.call();
                    _collapse();
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
