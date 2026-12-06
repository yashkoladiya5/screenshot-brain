import 'package:flutter/material.dart';

class SbAnimatedMarquee extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final double velocity;
  final Duration pauseDuration;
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
    if (widget.text != oldWidget.text) {
      // A new label must be measured again, and the old loop must stop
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

  Future<void> _startScrolling() async {
    if (!mounted || _scrolling || _reduceMotion) return;
    _scrolling = true;

    await Future.delayed(widget.pauseDuration);

    if (!mounted) return;

    final maxScrollExtent = _scrollController.position.maxScrollExtent;
    // A zero velocity divided to Infinity, and Duration's constructor throws
    // on a non-finite inMilliseconds (UnsupportedError inside the async
    // callback, so nothing rendered).
    final pixelsPerSecond = widget.velocity <= 0 ? 50.0 : widget.velocity;
    final scrollDuration = Duration(
      milliseconds: ((maxScrollExtent / pixelsPerSecond) * 1000).round(),
    );

    await _scrollController.animateTo(
      maxScrollExtent,
      duration: scrollDuration,
      curve: Curves.linear,
    );

    if (!mounted) return;

    _scrollController.jumpTo(0.0);

    // Re-enter the loop only if the label is still meant to scroll; the
    // previous iteration resets the flag so this does not deadlock.
    _scrolling = false;
    if (_needsScrolling) _startScrolling();
  }

  @override
  void dispose() {
    _scrolling = false;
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
          // With motion disabled the label cannot slide, so it clips with an
          // ellipsis instead of silently overflowing off-screen.
          overflow:
              _reduceMotion ? TextOverflow.ellipsis : TextOverflow.visible,
        );

        if (_reduceMotion) {
          return Align(
            alignment: Alignment.centerLeft,
            child: textWidget,
          );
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
