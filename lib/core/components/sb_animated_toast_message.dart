import 'dart:async';

import 'package:flutter/material.dart';

/// A pill-shaped toast: it bounces in from the top with a scale-up, holds
/// for [displayDuration], then fades and slides away before calling
/// [onDismissed] exactly once.
///
/// Tapping the toast dismisses it early (240 ms fade-out) so users are never
/// stuck waiting out the hold; a negative [displayDuration] is treated as 1
/// second. Under reduced motion the entrance and exit are skipped. The
/// message is announced to screen readers as a live region. Use [show] to
/// present the toast in an overlay near the top of the screen.
class SbAnimatedToastMessage extends StatefulWidget {
  /// The toast copy.
  final String message;

  /// Icon shown before the message; defaults to an info outline.
  final IconData icon;

  /// Background color of the pill; defaults to dark grey.
  final Color backgroundColor;

  /// Color of the icon and message; defaults to white.
  final Color textColor;

  /// How long the toast stays visible after entering; defaults to 3
  /// seconds.
  final Duration displayDuration;

  /// Called once, after the exit animation finishes or an early tap-dismiss
  /// completes.
  final VoidCallback onDismissed;

  const SbAnimatedToastMessage({
    super.key,
    required this.message,
    required this.onDismissed,
    this.icon = Icons.info_outline,
    this.backgroundColor = const Color(0xFF333333),
    this.textColor = Colors.white,
    this.displayDuration = const Duration(seconds: 3),
  });

  /// Static helper to easily show a toast on top of everything
  static void show(
    BuildContext context, {
    required String message,
    IconData icon = Icons.info_outline,
    Color backgroundColor = const Color(0xFF333333),
    Color textColor = Colors.white,
    Duration displayDuration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.paddingOf(context).top + 20, // SafeArea + 20
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: SbAnimatedToastMessage(
            message: message,
            icon: icon,
            backgroundColor: backgroundColor,
            textColor: textColor,
            displayDuration: displayDuration,
            onDismissed: () {
              entry.remove();
            },
          ),
        ),
      ),
    );

    overlay.insert(entry);
  }

  @override
  State<SbAnimatedToastMessage> createState() => _SbAnimatedToastMessageState();
}

class _SbAnimatedToastMessageState extends State<SbAnimatedToastMessage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    // Slide down from top
    _slideAnimation = Tween<double>(begin: -100.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.0,
          0.6,
          curve: Curves.easeOutBack,
        ), // Bouncy entrance
      ),
    );

    // Scale up slightly for impact
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    // Fade out when leaving
    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.7, 1.0, curve: Curves.easeIn),
      ),
    );

    _playSequence();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  bool _dismissed = false;
  Timer? _holdTimer;

  /// Fires the single dismissal callback; taps and the timed sequence can
  /// race, and the overlay must only be removed once.
  void _finish() {
    if (_dismissed || !mounted) return;
    _dismissed = true;
    widget.onDismissed();
  }

  Future<void> _playSequence() async {
    // 1. Animate in (reduced motion lands straight on the visible frame)
    await _controller.animateTo(0.6);
    if (!mounted || _dismissed) return;

    // 2. Hold for the display duration. A cancellable timer is used instead
    // of Future.delayed so a tap-dismiss does not leave the hold pending
    // (the overlay entry used to keep its state and timer alive for the
    // full hold even after being dismissed).
    final hold = widget.displayDuration.isNegative
        ? const Duration(seconds: 1)
        : widget.displayDuration;
    _holdTimer = Timer(hold, () {
      if (!mounted || _dismissed) return;
      _animateOut();
    });
  }

  Future<void> _animateOut() async {
    if (_reduceMotion) {
      _controller.value = 1.0;
    } else {
      await _controller.animateTo(1.0);
    }
    // The route can be popped while the exit animation runs; calling
    // onDismissed then would mutate a dead element tree.
    _finish();
  }

  /// A tap anywhere on the toast finishes the sequence early so users are
  /// never stuck waiting out the full hold time. The old implementation
  /// animated out but never reported the dismissal, leaving the overlay
  /// entry alive until the original hold expired.
  void _dismissNow() {
    if (!mounted || _dismissed) return;
    _holdTimer?.cancel();
    _controller
        .animateTo(
          1.0,
          duration: _reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 240),
        )
        .then((_) => _finish());
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: widget.message,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _dismissNow,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            // If we are in the second half of animation (leaving), we slide up slightly
            final double currentSlide = _controller.value > 0.6
                ? Tween<double>(
                    begin: 0.0,
                    end: -30.0,
                  ).transform((_controller.value - 0.6) / 0.4)
                : _slideAnimation.value;

            return Transform.translate(
              offset: Offset(0, currentSlide),
              child: Transform.scale(
                scale: _controller.value > 0.6 ? 1.0 : _scaleAnimation.value,
                child: Opacity(
                  // Only fade when leaving or entering
                  opacity: _controller.value < 0.2
                      ? (_controller.value / 0.2)
                      : _opacityAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 16.0,
                    ),
                    decoration: BoxDecoration(
                      color: widget.backgroundColor,
                      borderRadius: BorderRadius.circular(30.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 15,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.icon, color: widget.textColor),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            widget.message,
                            style: TextStyle(
                              color: widget.textColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
