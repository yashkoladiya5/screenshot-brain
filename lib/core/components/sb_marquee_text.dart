import 'package:flutter/material.dart';

/// A continuous marquee: when [text] overflows its container it scrolls
/// left at [velocity] pixels per second across a loop of text width plus
/// [blankSpace], repeating forever; text that fits renders once, clipped.
///
/// Overflow is measured with the ambient text direction and scale, so RTL
/// or large-font labels scroll the right distance. Under reduced motion the
/// text stays still and clips with an ellipsis instead of a mid-word cut.
/// Changing [text], [velocity], [blankSpace] or [style] restarts the
/// measurement; a non-finite or non-positive [velocity] falls back to 30
/// px/s and a non-positive [blankSpace] renders as no gap. Screen readers
/// hear [text] once.
class SbMarqueeText extends StatefulWidget {
  /// The text to display and scroll.
  final String text;

  /// Style of the text; null uses the inherited style.
  final TextStyle? style;

  /// Scroll speed in pixels per second; defaults to 30.
  final double velocity;

  /// Gap between the text and its repeated copy; defaults to 50.
  final double blankSpace;

  const SbMarqueeText({
    super.key,
    required this.text,
    this.style,
    this.velocity = 30.0,
    this.blankSpace = 50.0,
  });

  @override
  State<SbMarqueeText> createState() => _SbMarqueeTextState();
}

class _SbMarqueeTextState extends State<SbMarqueeText>
    with SingleTickerProviderStateMixin {
  late ScrollController _scrollController;
  late AnimationController _animationController;
  final _key = GlobalKey();

  double _textWidth = 0.0;
  bool _needsScroll = false;
  bool _reduceMotion = false;

  /// Current scroll distance of one full pass. Kept as a field so the single
  /// animation listener can read it without re-registering per loop.
  double _scrollDistance = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _animationController = AnimationController(vsync: this);
    // Register the tick listener exactly once. Previously _startAnimation()
    // added a new listener every cycle, so listeners piled up on every pass
    // and each forced another jumpTo per frame.
    _animationController.addListener(_syncScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calculateScroll();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion == _reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (_reduceMotion) {
      _animationController.stop();
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    } else if (_needsScroll) {
      _startAnimation();
    }
  }

  void _syncScroll() {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(_animationController.value * _scrollDistance);
  }

  @override
  void didUpdateWidget(covariant SbMarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.velocity != widget.velocity ||
        oldWidget.blankSpace != widget.blankSpace ||
        oldWidget.style != widget.style) {
      _animationController.stop();
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _calculateScroll();
      });
    }
  }

  void _calculateScroll() {
    if (!mounted) return;

    final RenderBox? renderBox =
        _key.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final containerWidth = renderBox.size.width;
      if (containerWidth <= 0) return;

      // Calculate text width with the ambient direction and text scale: a
      // hardcoded LTR 1x painter measured a different width than the Text
      // actually renders, so large-font or RTL labels either never scrolled
      // or scrolled with the wrong distance.
      final textPainter = TextPainter(
        text: TextSpan(text: widget.text, style: widget.style),
        maxLines: 1,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      _textWidth = textPainter.size.width;
      textPainter.dispose();

      setState(() {
        _needsScroll = _textWidth > containerWidth;
      });

      if (_needsScroll && !_reduceMotion) {
        _startAnimation();
      } else {
        _animationController.stop();
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      }
    }
  }

  void _startAnimation() {
    if (!mounted || _reduceMotion || !_needsScroll) return;
    _animationController.stop();
    _animationController.reset();

    // Duration based on velocity. A zero velocity divided to Infinity and
    // truncated, which throws; and a zero-length Duration handed to a
    // controller that then repeat()s spins the ticker at full CPU.
    final gap = widget.blankSpace.isFinite && widget.blankSpace > 0
        ? widget.blankSpace
        : 0.0;
    final distance = _textWidth + gap;
    // NaN velocity survived the `<= 0` check and made round() throw.
    final pixelsPerSecond = !widget.velocity.isFinite || widget.velocity <= 0
        ? 30.0
        : widget.velocity;
    final durationMs = ((distance / pixelsPerSecond) * 1000).round();

    _animationController.duration = Duration(
      milliseconds: durationMs < 1 ? 1 : durationMs,
    );
    _scrollDistance = distance;

    _animationController.forward().then((_) {
      if (mounted && _needsScroll && !_reduceMotion) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
        _startAnimation();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blankSpace = widget.blankSpace.isFinite && widget.blankSpace > 0
        ? widget.blankSpace
        : 0.0;
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: LayoutBuilder(
        key: _key,
        builder: (context, constraints) {
          if (_reduceMotion) {
            // Without motion the duplicated scrolling row would just clip
            // mid-word; show one ellipsised line instead.
            return Text(
              widget.text,
              style: widget.style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context).clamp(
                maxScaleFactor: 1.2,
              ),
            );
          }
          if (!_needsScroll) {
            return Text(
              widget.text,
              style: widget.style,
              maxLines: 1,
              overflow: TextOverflow.clip,
            );
          }

          return SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: [
                Text(widget.text, style: widget.style),
                SizedBox(width: blankSpace),
                Text(widget.text, style: widget.style),
              ],
            ),
          );
        },
      ),
    );
  }
}
