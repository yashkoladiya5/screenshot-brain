import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../design/tokens.dart';

/// A swipe-left-to-delete row: dragging [child] left reveals a
/// [backgroundColor] background with [backgroundIcon] anchored right — half
/// opacity until the delete threshold is crossed, when it pops to full color
/// and scales up to 1.2 — and releasing past [deleteThreshold] of the screen
/// width (or flicking faster than 800 px/s) slides the row off-screen over
/// 300 ms before calling [onDelete].
///
/// The row only moves left (rightward drags clamp to zero). Shorter drags
/// spring back elastically; under reduced motion the delete fires
/// immediately and snaps reset instantly. A non-finite [deleteThreshold]
/// falls back to 0.4 and valid values clamp to 0.05-1.0; a zero-width
/// viewport disables the gesture math. Announced with the hint "Swipe left
/// to delete" and a custom "Delete" semantic action.
class SbSwipeableDeleteItem extends StatefulWidget {
  /// The row's foreground content.
  final Widget child;

  /// Called when the item is deleted (after the slide-out).
  final VoidCallback onDelete;

  /// Icon shown on the revealed background; defaults to a white 30 px
  /// delete icon.
  final Widget backgroundIcon;

  /// Color of the revealed background; defaults to red accent.
  final Color backgroundColor;

  /// Fraction of the screen width the swipe must pass to delete; defaults
  /// to 0.4 and clamps to 0.05-1.0.
  final double deleteThreshold;

  const SbSwipeableDeleteItem({
    super.key,
    required this.child,
    required this.onDelete,
    this.backgroundIcon = const Icon(
      Icons.delete,
      color: Colors.white,
      size: 30,
    ),
    this.backgroundColor = Colors.redAccent,
    this.deleteThreshold = 0.4, // 40% of screen width
  });

  @override
  State<SbSwipeableDeleteItem> createState() => _SbSwipeableDeleteItemState();
}

class _SbSwipeableDeleteItemState extends State<SbSwipeableDeleteItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Animation<double>? _activeAnimation;
  bool _reduceMotion = false;
  double _dragOffset = 0.0;
  bool _willDelete = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Each pan armed a fresh Animation + listener on the shared controller; the
  // stale listener kept writing _dragOffset during the next gesture. One
  // field, one listener, detached before re-arming.
  void _arm(Tween<double> tween, Curve curve, VoidCallback? onDone) {
    _activeAnimation?.removeListener(_onAnimated);
    _activeAnimation = tween.animate(CurvedAnimation(parent: _controller, curve: curve));
    _activeAnimation!.addListener(_onAnimated);
    _controller.forward(from: 0.0).then((_) => onDone?.call());
  }

  void _onAnimated() {
    if (!mounted) return;
    setState(() {
      _dragOffset = _activeAnimation!.value;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      // Only allow swiping left (negative offset)
      _dragOffset += details.delta.dx;
      if (_dragOffset > 0) _dragOffset = 0;

      // Determine if we've crossed the threshold to trigger delete. A
      // non-finite threshold or zero-width viewport made this comparison
      // meaningless; clamp both sides.
      final double screenWidth = MediaQuery.sizeOf(context).width;
      final threshold = widget.deleteThreshold.isFinite
          ? widget.deleteThreshold.clamp(0.05, 1.0)
          : 0.4;
      _willDelete =
          screenWidth > 0 && (_dragOffset.abs() / screenWidth) > threshold;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth <= 0) return;

    // Snap back or delete based on threshold and velocity
    if (_willDelete || details.velocity.pixelsPerSecond.dx < -800) {
      // Animate off screen, then report the delete. Reduced motion reports
      // immediately instead of sliding out first.
      if (_reduceMotion) {
        setState(() {
          _dragOffset = 0.0;
          _willDelete = false;
        });
        widget.onDelete();
        return;
      }
      _arm(
        Tween<double>(begin: _dragOffset, end: -screenWidth),
        Curves.easeOut,
        () => widget.onDelete(),
      );
    } else {
      // Snap back to 0
      if (_reduceMotion) {
        setState(() {
          _dragOffset = 0.0;
          _willDelete = false;
        });
        return;
      }
      _arm(Tween<double>(begin: _dragOffset, end: 0.0), Curves.elasticOut, null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    // How much the item is currently swiped out (0.0 to 1.0+)
    final double swipePercent = screenWidth <= 0
        ? 0.0
        : _dragOffset.abs() / screenWidth;

    return Semantics(
      container: true,
      hint: 'Swipe left to delete',
      customSemanticsActions: {
        const CustomSemanticsAction(label: 'Delete'): widget.onDelete,
      },
      child: GestureDetector(
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        onPanCancel: () {
          setState(() {
            _dragOffset = 0;
            _willDelete = false;
          });
        },
        child: Stack(
          children: [
            // 1. The Background Action Layer (Revealed as you swipe)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: _willDelete
                      ? widget.backgroundColor
                      : widget.backgroundColor.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(SBRadius.md),
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 20.0),
                    child: Transform.scale(
                      // Pop the icon when it crosses the deletion threshold
                      scale: _willDelete
                          ? 1.2
                          : 0.8 + (swipePercent * 0.4).clamp(0.0, 0.2),
                      child: widget.backgroundIcon,
                    ),
                  ),
                ),
              ),
            ),

            // 2. The Actual Foreground Item (Shifts left based on drag)
            Transform.translate(
              offset: Offset(_dragOffset, 0),
              child: widget.child,
            ),
          ],
        ),
      ),
    );
  }
}
