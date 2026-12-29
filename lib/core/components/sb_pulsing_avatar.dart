import 'package:flutter/material.dart';
import 'sb_circular_avatar.dart';

/// An [SbCircularAvatar] with an optional pulsing halo behind it: a circle
/// in [pulseColor] that scales from 1.0x to 1.4x while fading out, looping
/// every [duration].
///
/// The pulse stops (and resets) when [isPulsing] is false or the platform
/// requests reduced motion, and a non-positive or non-finite [size] collapses
/// the avatar to zero. A non-positive [duration] is bumped to 1 ms because
/// `repeat()` asserts on zero-length durations.
class SbPulsingAvatar extends StatefulWidget {
  /// The avatar image's network URL.
  final String imageUrl;

  /// The avatar's diameter; defaults to `56`.
  final double size;

  /// The halo's color; defaults to `Colors.blue`.
  final Color pulseColor;

  /// One pulse cycle's length; defaults to 1500 ms.
  final Duration duration;

  /// Whether the halo pulses; defaults to true.
  final bool isPulsing;

  /// Optional screen-reader label; defaults to `Avatar`.
  final String? semanticLabel;

  const SbPulsingAvatar({
    super.key,
    required this.imageUrl,
    this.size = 56.0,
    this.pulseColor = Colors.blue,
    this.duration = const Duration(milliseconds: 1500),
    this.isPulsing = true,
    this.semanticLabel,
  });

  @override
  State<SbPulsingAvatar> createState() => _SbPulsingAvatarState();
}

class _SbPulsingAvatarState extends State<SbPulsingAvatar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _reduceMotion = false;

  void _syncPulse() {
    if (_reduceMotion || !widget.isPulsing) {
      _controller
        ..stop()
        ..reset();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncPulse();
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      // A zero/negative duration asserts in `repeat()`; keep a minimum beat.
      duration: widget.duration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.duration,
    );

    _animation = Tween<double>(
      begin: 1.0,
      end: 1.4,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _syncPulse();
  }

  @override
  void didUpdateWidget(SbPulsingAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.duration;
    }
    if (widget.isPulsing != oldWidget.isPulsing ||
        widget.duration != oldWidget.duration) {
      _syncPulse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;
    return Semantics(
      image: true,
      label: widget.semanticLabel ?? 'Avatar',
      excludeSemantics: true,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.isPulsing && !_reduceMotion)
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                final scale = _animation.value;
                // Fade out as it expands
                final opacity =
                    (1.4 - scale).clamp(0.0, 0.4) / 0.4; // 1.0 down to 0.0

                return Container(
                  width: size * scale,
                  height: size * scale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.pulseColor.withValues(alpha: opacity * 0.5),
                  ),
                );
              },
            ),
          SbCircularAvatar(imageUrl: widget.imageUrl, size: size),
        ],
      ),
    );
  }
}
