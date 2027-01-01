import 'package:flutter/material.dart';

/// One action button revealed by an [SbSwipeToAction] swipe: a white [icon]
/// over a white [label] on a [color] tile, invoking [onTap] after the row
/// closes.
class SbSwipeActionData {
  /// Label read by screen readers and shown under the icon.
  final String label;

  /// Icon shown above the label.
  final IconData icon;

  /// Fill color of the action tile.
  final Color color;

  /// Called after the row animates closed when the action is tapped.
  final VoidCallback onTap;

  const SbSwipeActionData({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}

/// A swipe-to-reveal row: dragging [child] horizontally slides it aside to
/// expose [leftActions] or [rightActions] — each an [actionWidth]-wide tile
/// shown only in the direction being dragged — with rubber-band resistance
/// past the full action width.
///
/// Releasing past [swipeThreshold] of the action row's width, or flicking
/// faster than 500 px/s, latches the row open; otherwise it springs back over
/// 300 ms with an ease-out-cubic curve. Tapping an action closes the row
/// first, then runs its callback; under reduced motion opens, closes and
/// resets snap instantly. Actions and width changes clamp the current offset
/// into the new range. The row is announced as "Swipe left or right for
/// actions" and each action as a labelled button.
class SbSwipeToAction extends StatefulWidget {
  /// The foreground row content that slides.
  final Widget child;

  /// Actions revealed by swiping right (anchored to the leading edge).
  final List<SbSwipeActionData>? leftActions;

  /// Actions revealed by swiping left (anchored to the trailing edge).
  final List<SbSwipeActionData>? rightActions;

  /// Width of each action tile; defaults to 80.
  final double actionWidth;

  /// Fraction of the action width the swipe must pass to latch; defaults to
  /// 0.3 and clamps to 0-1.
  final double swipeThreshold;

  const SbSwipeToAction({
    super.key,
    required this.child,
    this.leftActions,
    this.rightActions,
    this.actionWidth = 80.0,
    this.swipeThreshold = 0.3,
  });

  @override
  State<SbSwipeToAction> createState() => _SbSwipeToActionState();
}

class _SbSwipeToActionState extends State<SbSwipeToAction>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  double _dragOffset = 0.0;
  bool _isDragging = false;
  double _maxLeftOffset = 0.0;
  double _maxRightOffset = 0.0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _maxLeftOffset = (widget.leftActions?.length ?? 0) * _actionWidth;
    _maxRightOffset = (widget.rightActions?.length ?? 0) * _actionWidth;
  }

  double get _actionWidth => widget.actionWidth.isFinite
      ? (widget.actionWidth < 0 ? 0.0 : widget.actionWidth)
      : 0.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(SbSwipeToAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.leftActions != oldWidget.leftActions ||
        widget.rightActions != oldWidget.rightActions ||
        widget.actionWidth != oldWidget.actionWidth) {
      _maxLeftOffset = (widget.leftActions?.length ?? 0) * _actionWidth;
      _maxRightOffset = (widget.rightActions?.length ?? 0) * _actionWidth;
      _dragOffset = _dragOffset.clamp(-_maxRightOffset, _maxLeftOffset);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    if (_controller.isAnimating) return;

    setState(() {
      _isDragging = true;
    });
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (!_isDragging) return;

    setState(() {
      _dragOffset += details.delta.dx;

      // Add resistance when pulling past the max actions width
      if (_dragOffset > _maxLeftOffset) {
        _dragOffset = _maxLeftOffset + (_dragOffset - _maxLeftOffset) * 0.2;
      } else if (_dragOffset < -_maxRightOffset) {
        _dragOffset = -_maxRightOffset + (_dragOffset + _maxRightOffset) * 0.2;
      }
    });
  }

  void _onHorizontalDragCancel() {
    if (!_isDragging) return;
    setState(() {
      _isDragging = false;
      _dragOffset = 0;
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (!_isDragging) return;
    _isDragging = false;
    final threshold = widget.swipeThreshold.isFinite
        ? widget.swipeThreshold.clamp(0.0, 1.0)
        : 0.3;

    double targetOffset = 0.0;
    final double primaryVelocity = details.primaryVelocity ?? 0.0;

    // Check left swipe (revealing right actions)
    if (_dragOffset < 0 && widget.rightActions != null) {
      if (_dragOffset.abs() > _maxRightOffset * threshold ||
          primaryVelocity < -500) {
        targetOffset = -_maxRightOffset;
      }
    }
    // Check right swipe (revealing left actions)
    else if (_dragOffset > 0 && widget.leftActions != null) {
      if (_dragOffset > _maxLeftOffset * threshold || primaryVelocity > 500) {
        targetOffset = _maxLeftOffset;
      }
    }

    if (_reduceMotion) {
      setState(() {
        _dragOffset = targetOffset;
      });
      return;
    }

    _animation = Tween<double>(
      begin: _dragOffset,
      end: targetOffset,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() {
        _dragOffset = targetOffset;
      });
    });
  }

  void _closeAndExecute(VoidCallback action) {
    if (_reduceMotion) {
      setState(() {
        _dragOffset = 0.0;
      });
      action();
      return;
    }

    _animation = Tween<double>(
      begin: _dragOffset,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() {
        _dragOffset = 0.0;
      });
      action();
    });
  }

  @override
  Widget build(BuildContext context) {
    final displayOffset = _isDragging
        ? _dragOffset
        : (_controller.isAnimating ? _animation.value : _dragOffset);

    return Semantics(
      container: true,
      label: 'Swipe left or right for actions',
      child: Stack(
        children: [
          // Background Actions Layer
          Positioned.fill(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Left Actions
                if (widget.leftActions != null && displayOffset > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: widget.leftActions!
                        .map((action) => _buildActionButton(action))
                        .toList(),
                  )
                else
                  const SizedBox.shrink(),

                // Right Actions
                if (widget.rightActions != null && displayOffset < 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: widget.rightActions!
                        .map((action) => _buildActionButton(action))
                        .toList(),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),

          // Foreground Content
          GestureDetector(
            onHorizontalDragStart: _onHorizontalDragStart,
            onHorizontalDragUpdate: _onHorizontalDragUpdate,
            onHorizontalDragEnd: _onHorizontalDragEnd,
            onHorizontalDragCancel: _onHorizontalDragCancel,
            child: Transform.translate(
              offset: Offset(displayOffset, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: displayOffset != 0
                      ? [
                          BoxShadow(
                            color: Theme.of(
                              context,
                            ).colorScheme.shadow.withValues(alpha: 0.1),
                            blurRadius: 10,
                            offset: Offset(displayOffset > 0 ? 5 : -5, 0),
                          ),
                        ]
                      : null,
                ),
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(SbSwipeActionData action) {
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      onTap: () => _closeAndExecute(action.onTap),
      child: GestureDetector(
        onTap: () => _closeAndExecute(action.onTap),
        child: Container(
          width: _actionWidth,
          height: double.infinity,
          color: action.color,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(action.icon, color: Colors.white, size: 24),
              const SizedBox(height: 4),
              Text(
                action.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
