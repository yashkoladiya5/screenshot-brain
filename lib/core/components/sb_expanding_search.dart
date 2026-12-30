import 'package:flutter/material.dart';
import 'dart:math' as math;

/// An expanding search pill: a 56 px circular button that grows to fill its
/// parent (or 300 px when unconstrained, never below 56) over 300 ms with an
/// ease-in-out-cubic curve, fading and sliding in a text field while the
/// border and shadow lerp from [inactiveColor] to [activeColor].
///
/// Tapping the magnifier opens and focuses the field; the close button (or
/// losing focus while empty) collapses it, clears the text and reports an
/// empty string through [onChanged]. [onSubmitted] fires from the keyboard's
/// search action, and [onChanged] reports edits. Under reduced motion the
/// expand/collapse snaps.
class SbExpandingSearch extends StatefulWidget {
  /// Called when the keyboard search action is used.
  final ValueChanged<String>? onSubmitted;

  /// Called with the current text on every edit and with '' when closed.
  final ValueChanged<String>? onChanged;

  /// Placeholder shown in the field; defaults to "Search...".
  final String hintText;

  /// Accent color when open; defaults to blue accent.
  final Color activeColor;

  /// Muted color when closed; defaults to grey.
  final Color inactiveColor;

  const SbExpandingSearch({
    super.key,
    this.onSubmitted,
    this.onChanged,
    this.hintText = 'Search...',
    this.activeColor = Colors.blueAccent,
    this.inactiveColor = Colors.grey,
  });

  @override
  State<SbExpandingSearch> createState() => _SbExpandingSearchState();
}

class _SbExpandingSearchState extends State<SbExpandingSearch>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _widthAnimation;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isExpanded = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _widthAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );

    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _textController.text.isEmpty && _isExpanded) {
        _toggleExpand();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _controller.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _toggleExpand() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_reduceMotion) {
        _controller.value = _isExpanded ? 1.0 : 0.0;
      } else if (_isExpanded) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
      if (_isExpanded) {
        _focusNode.requestFocus();
      } else {
        _focusNode.unfocus();
        _textController.clear();
        if (widget.onChanged != null) widget.onChanged!('');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Assume maximum width if unconstrained, otherwise use constraint.
        // Never go below the closed-circle width: a narrower parent used to
        // produce a negative animated width and an inverted search field.
        final double availableWidth = constraints.maxWidth == double.infinity
            ? 300.0
            : constraints.maxWidth;
        final double minWidth = 56.0; // Size of the closed circle button
        final double maxWidth = math.max(minWidth, availableWidth);

        return AnimatedBuilder(
          animation: _widthAnimation,
          builder: (context, child) {
            final double currentWidth =
                minWidth + (_widthAnimation.value * (maxWidth - minWidth));
            final Color currentColor =
                Color.lerp(
                  widget.inactiveColor,
                  widget.activeColor,
                  _widthAnimation.value,
                ) ??
                widget.inactiveColor;

            return Container(
              width: currentWidth,
              height: 56.0,
              decoration: BoxDecoration(
                // A hardcoded white pill stayed white in the dark theme.
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(
                  28.0,
                ), // Always fully rounded ends
                boxShadow: [
                  BoxShadow(
                    color: currentColor.withValues(
                      alpha: 0.2 + (_widthAnimation.value * 0.1),
                    ),
                    blurRadius: 10.0 + (_widthAnimation.value * 10.0),
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(
                  color: currentColor.withValues(alpha: 0.5),
                  width: 1.5,
                ),
              ),
              child: Stack(
                children: [
                  // TextField (Fades and slides in)
                  Positioned(
                    left: 56.0, // Start text right after the search icon
                    right: 56.0, // Leave room for close button
                    top: 0,
                    bottom: 0,
                    child: Opacity(
                      opacity: _widthAnimation.value,
                      child: Transform.translate(
                        offset: Offset(20 * (1 - _widthAnimation.value), 0),
                        child: Center(
                          child: TextField(
                            controller: _textController,
                            focusNode: _focusNode,
                            onChanged: widget.onChanged,
                            onSubmitted: widget.onSubmitted,
                            textInputAction: TextInputAction.search,
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: InputDecoration(
                              hintText: widget.hintText,
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Search Icon (Always on left)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 56.0,
                    child: Semantics(
                      button: !_isExpanded,
                      enabled: !_isExpanded,
                      label: 'Open search',
                      onTap: _isExpanded ? null : _toggleExpand,
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: _isExpanded ? null : _toggleExpand,
                        behavior: HitTestBehavior.opaque,
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: _reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            child: Icon(
                              Icons.search,
                              key: ValueKey(_isExpanded),
                              color: currentColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Close Icon (Fades in on the right)
                  if (_widthAnimation.value > 0.1)
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      width: 56.0,
                      child: Opacity(
                        opacity: _widthAnimation.value,
                        child: Semantics(
                          button: true,
                          label: 'Close search',
                          onTap: _toggleExpand,
                          excludeSemantics: true,
                          child: GestureDetector(
                            onTap: _toggleExpand,
                            behavior: HitTestBehavior.opaque,
                            child: Center(
                              child: Icon(
                                Icons.close,
                                color: widget.inactiveColor,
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
      },
    );
  }
}
