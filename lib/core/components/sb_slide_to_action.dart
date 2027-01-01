import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// A slide-to-confirm pill: dragging the [slideColor] circular thumb across
/// the [width] x [height] track fades the [text] and grows a translucent
/// fill behind it; releasing past 80% of the travel animates the thumb to
/// the end over 300 ms (ease-out-cubic), swaps [icon] for a check and calls
/// [onActionCompleted] once the thumb lands.
///
/// Shorter drags spring back elastically over 300 ms. Under reduced motion
/// the thumb lands and fires instantly, or snaps back instantly. The thumb
/// is [height] wide, so the travel is width minus height; non-finite or
/// non-positive dimensions collapse to zero and disable dragging. Announced
/// to screen readers as [text] with a custom semantics action that fires the
/// callback for non-drag users.
class SbSlideToAction extends StatefulWidget {
  /// Called once the thumb reaches the end (or via the semantic action).
  final VoidCallback onActionCompleted;

  /// Label shown across the track; defaults to "Slide to confirm".
  final String text;

  /// Widget shown in the thumb before completion; replaced by a check icon
  /// afterwards. Defaults to a white chevron.
  final Widget icon;

  /// Width of the track; defaults to 300.
  final double width;

  /// Height of the track and thumb; defaults to 60.
  final double height;

  /// Color of the empty track; defaults to black12.
  final Color baseColor;

  /// Color of the thumb, its glow and the translucent fill; defaults to
  /// blue accent.
  final Color slideColor;

  const SbSlideToAction({
    super.key,
    required this.onActionCompleted,
    this.text = 'Slide to confirm',
    this.icon = const Icon(
      Icons.arrow_forward_ios,
      color: Colors.white,
      size: 20,
    ),
    this.width = 300.0,
    this.height = 60.0,
    this.baseColor = Colors.black12,
    this.slideColor = Colors.blueAccent,
  });

  @override
  State<SbSlideToAction> createState() => _SbSlideToActionState();
}

class _SbSlideToActionState extends State<SbSlideToAction>
    with SingleTickerProviderStateMixin {
  double _dragPosition = 0.0;
  bool _isCompleted = false;
  bool _reduceMotion = false;
  late AnimationController _springController;
  late Animation<double> _springAnimation;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    // Armed before first use so the controller listener can never read an
    // uninitialized animation.
    _springAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _springController, curve: Curves.easeOutCubic),
    );

    _springController.addListener(() {
      if (!mounted) return;
      setState(() {
        _dragPosition = _springAnimation.value;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  double get _width =>
      widget.width.isFinite && widget.width > 0 ? widget.width : 0.0;

  double get _height =>
      widget.height.isFinite && widget.height > 0 ? widget.height : 0.0;

  double get _maxDrag {
    final value = _width - _height;
    return value > 0 ? value : 0.0;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isCompleted || _maxDrag <= 0) return;

    setState(() {
      _dragPosition += details.delta.dx;
      // Clamp between 0 and max sliding distance (width - height)
      if (_dragPosition < 0) {
        _dragPosition = 0;
      } else if (_dragPosition > _maxDrag) {
        _dragPosition = _maxDrag;
      }
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_isCompleted) return;

    final maxDrag = _maxDrag;
    if (maxDrag <= 0) return;

    // If dragged past 80%, complete it
    if (_dragPosition > maxDrag * 0.8) {
      if (_reduceMotion) {
        // Land the thumb at the end and report completion immediately.
        setState(() {
          _dragPosition = maxDrag;
          _isCompleted = true;
        });
        widget.onActionCompleted();
        return;
      }

      _springAnimation = Tween<double>(begin: _dragPosition, end: maxDrag)
          .animate(
            CurvedAnimation(
              parent: _springController,
              curve: Curves.easeOutCubic,
            ),
          );

      _springController.forward(from: 0.0).then((_) {
        // The screen can be popped while the thumb slides; completing then
        // would call a callback on a dead element tree.
        if (!mounted) return;
        setState(() {
          _isCompleted = true;
        });
        widget.onActionCompleted();
      });
    } else {
      if (_reduceMotion) {
        setState(() {
          _dragPosition = 0.0;
        });
        return;
      }
      // Snap back to zero
      _springAnimation = Tween<double>(begin: _dragPosition, end: 0.0).animate(
        CurvedAnimation(parent: _springController, curve: Curves.elasticOut),
      );
      _springController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxDrag = _maxDrag;
    final progress = maxDrag <= 0 ? 0.0 : _dragPosition / maxDrag;
    final opacity = 1.0 - progress.clamp(0.0, 1.0);

    return Semantics(
      container: true,
      label: widget.text,
      customSemanticsActions: {
        CustomSemanticsAction(label: widget.text): () {
          if (!_isCompleted) widget.onActionCompleted();
        },
      },
      excludeSemantics: true,
      child: Container(
        width: _width,
        height: _height,
        decoration: BoxDecoration(
          color: widget.baseColor,
          borderRadius: BorderRadius.circular(_height / 2),
        ),
        child: Stack(
          children: [
            // Background Text
            Center(
              child: Opacity(
                opacity: opacity,
                child: Text(
                  widget.text,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black54,
                  ),
                ),
              ),
            ),

            // The filled track that follows the slider
            Container(
              width: _dragPosition + _height,
              height: _height,
              decoration: BoxDecoration(
                color: widget.slideColor.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(_height / 2),
              ),
            ),

            // The Draggable Button
            Positioned(
              left: _dragPosition,
              top: 0,
              bottom: 0,
              child: GestureDetector(
                onPanUpdate: _onPanUpdate,
                onPanEnd: _onPanEnd,
                child: Container(
                  width: _height,
                  height: _height,
                  decoration: BoxDecoration(
                    color: widget.slideColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: widget.slideColor.withValues(alpha: 0.4),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isCompleted
                        ? const Icon(Icons.check, color: Colors.white)
                        : widget.icon,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
