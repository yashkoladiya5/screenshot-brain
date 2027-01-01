import 'package:flutter/material.dart';
import 'dart:async';

/// A marquee text ticker: when [text] is wider than its box it scrolls left
/// with a linear animation at [velocity] pixels per second, pauses 500 ms,
/// jumps back and repeats — rendered as two copies separated by
/// [blankSpace] so the loop looks seamless.
///
/// Text that fits does not scroll or duplicate. A non-positive [velocity]
/// falls back to 30 px/s (zero would divide to Infinity). Under reduced
/// motion the ticker is replaced by a single ellipsized line, text scale
/// clamped to 1.2. Changing [text] restarts the loop from the start.
/// [style] defaults to body large.
class SbScrollingTextTicker extends StatefulWidget {
  /// The text to scroll; shown twice for a seamless loop.
  final String text;

  /// Style of the text; null uses the theme's body large.
  final TextStyle? style;

  /// Scroll speed in logical pixels per second; defaults to 50.
  final double velocity;

  /// Gap between the two copies of the text; defaults to 50.
  final double blankSpace;

  const SbScrollingTextTicker({
    super.key,
    required this.text,
    this.style,
    this.velocity = 50.0,
    this.blankSpace = 50.0,
  });

  @override
  State<SbScrollingTextTicker> createState() => _SbScrollingTextTickerState();
}

class _SbScrollingTextTickerState extends State<SbScrollingTextTicker>
    with SingleTickerProviderStateMixin {
  late ScrollController _scrollController;
  Timer? _timer;
  bool _isScrolling = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startScrolling();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _timer?.cancel();
      _isScrolling = false;
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
    } else if (!_isScrolling) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startScrolling();
      });
    }
  }

  void _startScrolling() {
    if (_isScrolling || _reduceMotion || !mounted) return;
    _isScrolling = true;
    _scroll();
  }

  void _scroll() {
    if (!_scrollController.hasClients || !mounted) return;

    final maxExtent = _scrollController.position.maxScrollExtent;
    final currentPosition = _scrollController.position.pixels;

    // If the text is shorter than the viewport, don't scroll
    if (maxExtent <= 0) {
      _isScrolling = false;
      return;
    }

    final distanceToScroll = maxExtent - currentPosition;
    // A zero velocity divided to Infinity, and Infinity.toInt() throws
    // UnsupportedError inside this callback, so the ticker never scrolled and
    // only logged.
    final pixelsPerSecond = widget.velocity <= 0 ? 30.0 : widget.velocity;
    final durationMs = ((distanceToScroll / pixelsPerSecond) * 1000).round();

    _scrollController
        .animateTo(
          maxExtent,
          duration: Duration(milliseconds: durationMs < 1 ? 1 : durationMs),
          curve: Curves.linear,
        )
        .then((_) {
          if (!mounted) return;
          _timer = Timer(const Duration(milliseconds: 500), () {
            if (mounted) {
              _scrollController.jumpTo(0);
              _scroll();
            }
          });
        });
  }

  @override
  void didUpdateWidget(SbScrollingTextTicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text) {
      // The controller may not be attached yet during a rebuild; the old
      // unconditional jumpTo threw a "no clients" assertion.
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      _isScrolling = false;
      _timer?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startScrolling();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) {
      // Auto-scrolling is motion; without it the label is clipped with an
      // ellipsis instead of showing a duplicated, off-screen copy.
      return Text(
        widget.text,
        style: widget.style ?? Theme.of(context).textTheme.bodyLarge,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textScaler: MediaQuery.textScalerOf(context).clamp(
          maxScaleFactor: 1.2,
        ),
      );
    }
    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.text,
            style: widget.style ?? Theme.of(context).textTheme.bodyLarge,
          ),
          SizedBox(width: widget.blankSpace),
          Text(
            widget.text,
            style: widget.style ?? Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
