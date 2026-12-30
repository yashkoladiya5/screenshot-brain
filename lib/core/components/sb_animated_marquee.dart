import 'dart:async';
import 'package:flutter/material.dart';

/// A single-line marquee: when [text] is wider than the available space it
/// pauses for [pauseDuration], scrolls left to the end at [velocity] pixels
/// per second, jumps back and repeats, with [blankSpace] between the text
/// and its repeated copy.
///
/// Text that fits stays still. Changing [text], [velocity], [blankSpace] or
/// [pauseDuration] restarts the measurement. Under reduced motion the text
/// stops scrolling and clips with an ellipsis; a non-positive [velocity]
/// falls back to 50 px/s. Text scale is capped at 1.2.
class SbAnimatedMarquee extends StatefulWidget {
  /// The text to scroll; shown once when it fits.
  final String text;

  /// Text style of the scrolling label; null uses the inherited style.
  final TextStyle? style;

  /// Scroll speed in logical pixels per second; defaults to 50.
  final double velocity;

  /// Delay before each scroll pass; defaults to 1 second.
  final Duration pauseDuration;

  /// Gap between the text and its repeated copy; defaults to 50.
  final double blankSpace;

  const SbAnimatedMarquee({
    super.key,
    required this.text,
    this.style,
    this.velocity = 50.0,
    this.pauseDuration = const Duration(seconds: 1),
    this.blankSpace = 50.0,
  });

  @override
  State<SbAnimatedMarquee> createState() => _SbAnimatedMarqueeState();
}

class _SbAnimatedMarqueeState extends State<SbAnimatedMarquee>
    with SingleTickerProviderStateMixin {
  late ScrollController _scrollController;
  bool _needsScrolling = false;
  bool _reduceMotion = false;

  /// Guards against starting a second scroll loop when the widget is
  /// re-checked (e.g. after a text change) while the first is still running.
  bool _scrolling = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScrollability();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion == _reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (_reduceMotion) {
      _scrolling = false;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    } else {
      // Motion was re-enabled; measure again and start the loop if needed.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkScrollability();
      });
    }
  }

  @override
  void didUpdateWidget(covariant SbAnimatedMarquee oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text ||
        widget.velocity != oldWidget.velocity ||
        widget.blankSpace != oldWidget.blankSpace ||
        widget.pauseDuration != oldWidget.pauseDuration) {
      // A new label/speed must be measured again, and the old loop must stop
      // scrolling text that no longer exists.
      _scrolling = false;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkScrollability();
      });
    }
  }

  void _checkScrollability() {
    if (!mounted) return;

    if (_scrollController.hasClients) {
      final maxScrollExtent = _scrollController.position.maxScrollExtent;
      setState(() {
        _needsScrolling = maxScrollExtent > 0;
      });

      if (_needsScrolling) {
        _startScrolling();
      }
    }
  }

  Timer? _pauseTimer;
  Completer<void>? _pauseCompleter;

  Future<void> _startScrolling() async {
    if (!mounted || _scrolling || _reduceMotion) return;
    _scrolling = true;

    // Cancellable pause: a Future.delayed left a 1s timer pending after the
    // marquee was disposed, and the test binding (and hot reload) noticed.
    final pause = Completer<void>();
    _pauseCompleter = pause;
    _pauseTimer?.cancel();
    _pauseTimer = Timer(widget.pauseDuration, () {
      if (!pause.isCompleted) pause.complete();
    });
    await pause.future;
    _pauseTimer = null;
    _pauseCompleter = null;

    // The scroll view can disappear while the pause is pending (a rebuild
    // swaps the marquee for a plain label, reduce-motion turns on, etc.).
    // Reading `position` on a detached controller throws.
    if (!mounted || _reduceMotion || !_scrollController.hasClients) {
      _scrolling = false;
      return;
    }

    final maxScrollExtent = _scrollController.position.maxScrollExtent;
    if (maxScrollExtent <= 0) {
      _scrolling = false;
      return;
    }
    // A zero velocity divided to Infinity, and Duration's constructor throws
    // on a non-finite inMilliseconds (UnsupportedError inside the async
    // callback, so nothing rendered).
    final pixelsPerSecond = widget.velocity <= 0 ? 50.0 : widget.velocity;
    final durationMs = ((maxScrollExtent / pixelsPerSecond) * 1000).round();
    final scrollDuration = Duration(
      milliseconds: durationMs < 1 ? 1 : durationMs,
    );

    await _scrollController.animateTo(
      maxScrollExtent,
      duration: scrollDuration,
      curve: Curves.linear,
    );

    if (!mounted || !_scrollController.hasClients) {
      _scrolling = false;
      return;
    }

    _scrollController.jumpTo(0.0);

    // Re-enter the loop only if the label is still meant to scroll; the
    // previous iteration resets the flag so this does not deadlock.
    _scrolling = false;
    if (_needsScrolling) _startScrolling();
  }

  @override
  void dispose() {
    _scrolling = false;
    _pauseTimer?.cancel();
    _pauseTimer = null;
    final pause = _pauseCompleter;
    if (pause != null && !pause.isCompleted) pause.complete();
    _pauseCompleter = null;
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textWidget = Text(
          widget.text,
          style: widget.style,
          maxLines: 1,
          textScaler: MediaQuery.textScalerOf(context).clamp(
            maxScaleFactor: 1.2,
          ),
          // With motion disabled the label cannot slide, so it clips with an
          // ellipsis instead of silently overflowing off-screen.
          overflow: _reduceMotion
              ? TextOverflow.ellipsis
              : TextOverflow.visible,
        );

        if (_reduceMotion) {
          return Align(alignment: Alignment.centerLeft, child: textWidget);
        }

        return SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              textWidget,
              if (_needsScrolling) ...[
                SizedBox(width: widget.blankSpace),
                textWidget,
              ],
            ],
          ),
        );
      },
    );
  }
}
