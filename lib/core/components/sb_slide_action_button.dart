import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../design/tokens.dart';

/// A slide-to-confirm button: dragging the 56 px circular thumb across the
/// track fills it with [activeColor] and fades the [text] out; releasing
/// within 10 px of the end completes the action, locking the thumb at the
/// end with a check icon and firing [onComplete] exactly once.
///
/// Releasing earlier resets the thumb over 300 ms from its captured start
/// (snapping instantly under reduced motion). The active fill grows from
/// 20% to solid alpha with progress. A non-finite or negative available
/// width collapses the track to zero and disables the drag. Announced to
/// screen readers as "Slide to TEXT" with a percentage value and a custom
/// semantics action for non-drag users.
class SbSlideActionButton extends StatefulWidget {
  /// Label shown across the track; fades as the thumb advances.
  final String text;

  /// Called once when the slide completes.
  final VoidCallback onComplete;

  /// Track fill color; defaults to the theme's surface container.
  final Color? baseColor;

  /// Fill and completion color; defaults to the theme's primary.
  final Color? activeColor;

  /// Optional custom thumb content; defaults to a right-pointing chevron.
  final Widget? icon;

  const SbSlideActionButton({
    super.key,
    required this.text,
    required this.onComplete,
    this.baseColor,
    this.activeColor,
    this.icon,
  });

  @override
  State<SbSlideActionButton> createState() => _SbSlideActionButtonState();
}

class _SbSlideActionButtonState extends State<SbSlideActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _resetController;
  double _dragPosition = 0.0;
  bool _isCompleted = false;
  bool _reduceMotion = false;
  double _resetStart = 0.0;
  final double _thumbSize = 56.0;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _resetController.addListener(() {
      if (!mounted) return;
      setState(() {
        // Lerp from a captured start: multiplying the live value each tick
        // compounded the easing and made an interrupted reset jump.
        _dragPosition = _resetStart * (1 - _resetController.value);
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
    _resetController.dispose();
    super.dispose();
  }

  double _maxDrag(double maxWidth) {
    final value = maxWidth - _thumbSize;
    return value < 0 ? 0.0 : value;
  }

  void _onPanUpdate(DragUpdateDetails details, double maxWidth) {
    if (_isCompleted) return;
    final maxDrag = _maxDrag(maxWidth);

    setState(() {
      _dragPosition = (_dragPosition + details.delta.dx).clamp(0.0, maxDrag);
    });
  }

  void _onPanEnd(DragEndDetails details, double maxWidth) {
    if (_isCompleted) return;

    final maxDrag = _maxDrag(maxWidth);
    if (maxDrag > 0 && _dragPosition >= maxDrag - 10) {
      _complete(maxDrag);
    } else {
      // Reset (reduced motion snaps back instantly)
      _resetStart = _dragPosition;
      if (_reduceMotion) {
        setState(() {
          _dragPosition = 0.0;
        });
      } else {
        _resetController.forward(from: 0.0);
      }
    }
  }

  void _complete(double maxDrag) {
    if (_isCompleted) return;
    setState(() {
      _isCompleted = true;
      _dragPosition = maxDrag;
    });
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bg = widget.baseColor ?? colorScheme.surfaceContainerHighest;
    final active = widget.activeColor ?? colorScheme.primary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? (constraints.maxWidth < 0 ? 0.0 : constraints.maxWidth)
            : 0.0;
        final maxDrag = _maxDrag(maxWidth);
        final progress = maxDrag <= 0
            ? 0.0
            : (_dragPosition / maxDrag).clamp(0.0, 1.0);

        return Semantics(
          container: true,
          label: 'Slide to ${widget.text}',
          value: '${(progress * 100).round()}%',
          customSemanticsActions: {
            CustomSemanticsAction(label: widget.text): () => _complete(maxDrag),
          },
          excludeSemantics: true,
          child: Container(
            width: maxWidth,
            height: _thumbSize,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(SBRadius.full),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Stack(
              children: [
                // Background fill
                Container(
                  width: _thumbSize + _dragPosition,
                  height: _thumbSize,
                  decoration: BoxDecoration(
                    color: active.withValues(alpha: 0.2 + (0.8 * progress)),
                    borderRadius: BorderRadius.circular(SBRadius.full),
                  ),
                ),
                // Text
                Center(
                  child: Opacity(
                    opacity: (1.0 - progress).clamp(0.0, 1.0),
                    child: Text(
                      widget.text,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                // Thumb
                Positioned(
                  left: _dragPosition,
                  top: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onPanUpdate: (details) => _onPanUpdate(details, maxWidth),
                    onPanEnd: (details) => _onPanEnd(details, maxWidth),
                    child: Container(
                      width: _thumbSize,
                      height: _thumbSize,
                      decoration: BoxDecoration(
                        color: _isCompleted ? active : colorScheme.surface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.shadow.withValues(alpha: 0.1),
                            blurRadius: 6,
                            offset: const Offset(2, 0),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _isCompleted
                            ? Icon(
                                Icons.check_rounded,
                                color: colorScheme.onPrimary,
                              )
                            : widget.icon ??
                                  Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    color: active,
                                    size: 20,
                                  ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
