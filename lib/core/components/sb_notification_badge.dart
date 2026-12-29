import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A notification badge overlaid on [child]: a pill with the unread count
/// that pops (scale 1.0 → 1.3 → 1.0) whenever the count increases.
///
/// Counts above 99 render as "99+"; a negative count is treated as `0`, and
/// the badge is hidden at zero unless [showZero] is true. The badge is
/// announced to screen readers as a live region ("1 notification" /
/// "N notifications"). A non-finite [offset] component falls back to the
/// anchored corner instead of asserting inside the layout, and the pop
/// animation is skipped under reduced motion.
class SbNotificationBadge extends StatefulWidget {
  /// The widget the badge overlays (icon, avatar, ...).
  final Widget child;

  /// The unread count to display.
  final int count;

  /// The badge's fill color; defaults to `colorScheme.error`.
  final Color? badgeColor;

  /// The count's text color; defaults to `colorScheme.onError`.
  final Color? textColor;

  /// Whether to show the badge when the count is zero; defaults to false.
  final bool showZero;

  /// The badge's position relative to the child's top-right corner;
  /// defaults to `Offset(6, -6)`.
  final Offset offset;

  const SbNotificationBadge({
    super.key,
    required this.child,
    required this.count,
    this.badgeColor,
    this.textColor,
    this.showZero = false,
    this.offset = const Offset(6, -6),
  });

  @override
  State<SbNotificationBadge> createState() => _SbNotificationBadgeState();
}

class _SbNotificationBadgeState extends State<SbNotificationBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  int _previousCount = 0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _previousCount = widget.count;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.3,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.3,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.elasticIn)),
        weight: 50,
      ),
    ]).animate(_controller);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion && !_reduceMotion && _controller.isAnimating) {
      _controller.value = 1.0;
    }
    _reduceMotion = reduceMotion;
  }

  @override
  void didUpdateWidget(SbNotificationBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count != oldWidget.count) {
      if (widget.count > _previousCount) {
        if (_reduceMotion) {
          // Show the bumped badge at its resting scale immediately.
          _controller.value = 1.0;
        } else {
          _controller.forward(from: 0.0);
        }
      }
      _previousCount = widget.count;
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
    final colorScheme = theme.colorScheme;

    final bg = widget.badgeColor ?? colorScheme.error;
    final fg = widget.textColor ?? colorScheme.onError;

    final int safeCount = widget.count < 0 ? 0 : widget.count;
    final bool shouldShow = safeCount > 0 || widget.showZero;
    final String displayCount = safeCount > 99 ? '99+' : safeCount.toString();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (shouldShow)
          Positioned(
            // A NaN caller offset asserted inside the Positioned layout;
            // fall back to the anchored corner.
            right: widget.offset.dx.isFinite ? widget.offset.dx : 0.0,
            top: widget.offset.dy.isFinite ? widget.offset.dy : 0.0,
            child: Semantics(
              container: true,
              liveRegion: true,
              label: safeCount == 1
                  ? '1 notification'
                  : '$safeCount notifications',
              excludeSemantics: true,
              child: AnimatedBuilder(
                animation: _scaleAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value,
                    child: child,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(SBRadius.full),
                    border: Border.all(color: colorScheme.surface, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: bg.withValues(alpha: 0.4),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 20,
                    minHeight: 20,
                  ),
                  child: Center(
                    child: Text(
                      displayCount,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                        height: 1.0,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
