import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// A split-flap departure-board display: [text] is laid out one flap per
/// character, and whenever [text] changes each changed flap performs a
/// 300 ms flip animation — the old glyph's top half folds down over the new
/// glyph's bottom half, showing the old top static above and the new bottom
/// below — with the shorter of the old/new strings padded with spaces so the
/// row does not jump.
///
/// Each flap is [widthPerChar] x [height] on a dark background with [spacing]
/// between them, [backgroundColor] (default surface container) behind bold
/// headline text ([textStyle]). Under reduced motion glyphs swap instantly
/// without flipping. Non-finite or non-positive widths, heights or spacing
/// render as zero. The whole row is announced to screen readers as [text]
/// (falling back to a neutral bold style if a custom theme lacks a headline
/// token).
class SbSplitFlapDisplay extends StatefulWidget {
  /// The text to display; changes flip each affected flap.
  final String text;

  /// Style of the glyphs; null uses bold headline medium on-surface.
  final TextStyle? textStyle;

  /// Fill behind each flap's glyph; defaults to the theme's surface
  /// container.
  final Color? backgroundColor;

  /// Width of each flap; defaults to 40 and clamps to zero.
  final double widthPerChar;

  /// Height of each flap; defaults to 60 and clamps to zero.
  final double height;

  /// Gap between flaps; defaults to 4 and clamps to zero.
  final double spacing;

  const SbSplitFlapDisplay({
    super.key,
    required this.text,
    this.textStyle,
    this.backgroundColor,
    this.widthPerChar = 40.0,
    this.height = 60.0,
    this.spacing = 4.0,
  });

  @override
  State<SbSplitFlapDisplay> createState() => _SbSplitFlapDisplayState();
}

class _SbSplitFlapDisplayState extends State<SbSplitFlapDisplay> {
  // Store previous text to know what characters need to flip
  String _oldText = '';

  @override
  void initState() {
    super.initState();
    _oldText = widget.text;
  }

  @override
  void didUpdateWidget(SbSplitFlapDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text) {
      _oldText = oldWidget.text;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Pad the shorter string with spaces so they match in length during transition
    String currentText = widget.text;
    String previousText = _oldText;

    final int maxLength = math.max(currentText.length, previousText.length);
    currentText = currentText.padRight(maxLength, ' ');
    previousText = previousText.padRight(maxLength, ' ');
    // The `< 0` guards let NaN through (NaN < 0 is false) and the NaN
    // reached the flap boxes and Text styles below; require finite values.
    final width = widget.widthPerChar.isFinite && widget.widthPerChar > 0
        ? widget.widthPerChar
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final spacing = widget.spacing.isFinite && widget.spacing > 0
        ? widget.spacing
        : 0.0;

    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(maxLength, (index) {
          final char = currentText[index];
          final oldChar = previousText[index];

          return Padding(
            padding: EdgeInsets.only(
              right: index == maxLength - 1 ? 0 : spacing,
            ),
            child: _SplitFlapCharacter(
              character: char,
              oldCharacter: oldChar,
              width: width,
              height: height,
              textStyle: widget.textStyle,
              backgroundColor: widget.backgroundColor,
            ),
          );
        }),
      ),
    );
  }
}

class _SplitFlapCharacter extends StatefulWidget {
  final String character;
  final String oldCharacter;
  final double width;
  final double height;
  final TextStyle? textStyle;
  final Color? backgroundColor;

  const _SplitFlapCharacter({
    required this.character,
    required this.oldCharacter,
    required this.width,
    required this.height,
    this.textStyle,
    this.backgroundColor,
  });

  @override
  State<_SplitFlapCharacter> createState() => _SplitFlapCharacterState();
}

class _SplitFlapCharacterState extends State<_SplitFlapCharacter>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  String _currentChar = ' ';
  String _nextChar = ' ';
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _currentChar = widget.oldCharacter;
    _nextChar = widget.character;

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    if (_currentChar != _nextChar) {
      _controller.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion && _controller.isAnimating) {
      // Reduced motion swaps the glyph without the flap flip.
      _controller.stop();
      _controller.value = 0.0;
      setState(() {
        _currentChar = _nextChar;
      });
    }
  }

  @override
  void didUpdateWidget(_SplitFlapCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.character != _nextChar) {
      _currentChar = _nextChar;
      _nextChar = widget.character;
      if (_reduceMotion) {
        // Land on the final glyph directly; the static top/bottom panels
        // already render it.
        _currentChar = _nextChar;
        _controller.value = 0.0;
      } else {
        _controller.reset();
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg =
        widget.backgroundColor ?? theme.colorScheme.surfaceContainerHighest;
    final style =
        widget.textStyle ??
        theme.textTheme.headlineMedium?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ) ??
        // A theme with no headline token (custom/minimal themes) used to
        // hand a null style to the panel and crash on the force-unwrap.
        TextStyle(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        );

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: Colors.black, // Dark gap behind flaps
        borderRadius: BorderRadius.circular(SBRadius.sm),
      ),
      child: Stack(
        children: [
          // 1. Static Top Half (Shows Next Char)
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 0.5,
              child: _buildPanel(_nextChar, bg, style),
            ),
          ),

          // 2. Static Bottom Half (Shows Current Char)
          ClipRect(
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: 0.5,
              child: _buildPanel(_currentChar, bg, style),
            ),
          ),

          // 3. Animated Flap
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final double value = _controller.value;

              if (value == 0.0) {
                // If not animating, don't show the extra flap
                return const SizedBox.shrink();
              }

              // The flap flips from 0 to pi (180 degrees)
              final double angle = value * math.pi;

              // Top flap falls down (0 to pi/2)
              if (value <= 0.5) {
                return Transform(
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.002)
                    ..rotateX(-angle),
                  alignment: Alignment.center,
                  child: ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: 0.5,
                      child: _buildPanel(_currentChar, bg, style),
                    ),
                  ),
                );
              }
              // Bottom flap falls into place (pi/2 to pi)
              else {
                return Transform(
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.002)
                    ..rotateX(math.pi - angle),
                  alignment: Alignment.center,
                  child: ClipRect(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      heightFactor: 0.5,
                      child: _buildPanel(_nextChar, bg, style),
                    ),
                  ),
                );
              }
            },
          ),

          // Horizontal divider line
          Align(
            alignment: Alignment.center,
            child: Container(
              height: 2,
              color: Colors.black.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanel(
    String char,
    Color bg,
    TextStyle style,
  ) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SBRadius.sm),
      ),
      alignment: Alignment.center,
      child: Text(char, style: style),
    );
  }
}
