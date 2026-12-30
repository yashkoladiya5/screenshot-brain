import 'package:flutter/material.dart';

/// A pill-shaped search field that expands from a 50 px circular button to
/// [expandedWidth] over 300 ms with an ease-out-quart curve.
///
/// Tapping the magnifier expands and focuses the field; tapping again (or
/// the close button shown once fully open) submits non-empty text through
/// [onSubmitted], or closes and clears the field when empty. Losing focus
/// while empty also collapses the search. [onChanged] reports edits and is
/// called with an empty string on close. Under reduced motion the
/// expand/collapse snaps instead of animating. Non-finite or sub-50
/// [expandedWidth] values clamp to 50.
class SbAnimatedExpandingSearch extends StatefulWidget {
  /// Called with the entered text when the search is submitted.
  final ValueChanged<String>? onSubmitted;

  /// Called with the current text on every edit, and with '' when closed.
  final ValueChanged<String>? onChanged;

  /// Placeholder shown in the field; defaults to "Search...".
  final String hintText;

  /// Fill color of the pill; defaults to light grey.
  final Color backgroundColor;

  /// Color of the search, clear and hint elements; defaults to grey.
  final Color iconColor;

  /// Color of the entered text; defaults to black87.
  final Color textColor;

  /// Width the pill expands to; defaults to 300 and clamps to at least 50.
  final double expandedWidth;

  /// Autofocus and expand as soon as the widget is first laid out.
  final bool autofocus;

  /// Accessibility label for the collapsed search affordance.
  final String semanticLabel;

  const SbAnimatedExpandingSearch({
    super.key,
    this.onSubmitted,
    this.onChanged,
    this.hintText = 'Search...',
    this.backgroundColor = const Color(0xFFF0F0F0),
    this.iconColor = Colors.grey,
    this.textColor = Colors.black87,
    this.expandedWidth = 300.0,
    this.autofocus = false,
    this.semanticLabel = 'Search',
  });

  @override
  State<SbAnimatedExpandingSearch> createState() =>
      _SbAnimatedExpandingSearchState();
}

class _SbAnimatedExpandingSearchState extends State<SbAnimatedExpandingSearch>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _widthAnimation;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isExpanded = false;
  bool _reduceMotion = false;

  static double _safeExpandedWidth(double value) =>
      value.isFinite && value > 50.0 ? value : 50.0;

  void _rebuildTween() {
    _widthAnimation = Tween<double>(
      begin: 50.0,
      end: _safeExpandedWidth(widget.expandedWidth),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart));
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _rebuildTween();

    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _textController.text.isEmpty) {
        _closeSearch();
      }
    });

    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isExpanded) _toggleSearch();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(SbAnimatedExpandingSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expandedWidth != oldWidget.expandedWidth) {
      _rebuildTween();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    if (_isExpanded) {
      if (_textController.text.isNotEmpty) {
        widget.onSubmitted?.call(_textController.text);
      } else {
        _closeSearch();
      }
    } else {
      setState(() {
        _isExpanded = true;
      });
      if (_reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
      _focusNode.requestFocus();
    }
  }

  void _closeSearch() {
    setState(() {
      _isExpanded = false;
    });
    if (_reduceMotion) {
      _controller.value = 0;
    } else {
      _controller.reverse();
    }
    _focusNode.unfocus();
    _textController.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          height: 50.0,
          width: _widthAnimation.value,
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: BorderRadius.circular(25.0),
            boxShadow: _isExpanded
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: _isExpanded ? 'Submit search' : widget.semanticLabel,
                onTap: _toggleSearch,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: _toggleSearch,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 50.0,
                    height: 50.0,
                    child: Center(
                      child: Icon(Icons.search, color: widget.iconColor),
                    ),
                  ),
                ),
              ),

              Expanded(
                child: ExcludeSemantics(
                  excluding: !_isExpanded,
                  child: Opacity(
                    opacity: _controller.value,
                    child: IgnorePointer(
                      ignoring: !_isExpanded,
                      child: TextField(
                        controller: _textController,
                        focusNode: _focusNode,
                        onChanged: widget.onChanged,
                        onSubmitted: widget.onSubmitted,
                        textInputAction: TextInputAction.search,
                        style: TextStyle(color: widget.textColor),
                        decoration: InputDecoration(
                          hintText: widget.hintText,
                          hintMaxLines: 1,
                          hintStyle: TextStyle(
                            color: widget.iconColor.withValues(alpha: 0.7),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.only(right: 16.0),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              if (_isExpanded && _controller.value > 0.5)
                Opacity(
                  opacity: (_controller.value - 0.5) * 2,
                  child: Semantics(
                    button: true,
                    label: 'Clear search',
                    onTap: _closeSearch,
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: _closeSearch,
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: 50.0,
                        height: 50.0,
                        child: Center(
                          child: Icon(
                            Icons.close,
                            color: widget.iconColor,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
