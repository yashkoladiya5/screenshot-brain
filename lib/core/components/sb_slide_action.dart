import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../design/tokens.dart';

/// A slide-to-confirm control: dragging the circular thumb across the pill
/// (fading the uppercase [text] as it goes) completes the action once it
/// reaches 90% of the track.
///
/// On completion the thumb turns into a spinner and [onSlideCompleted] runs;
/// if its future resolves false or throws (logged) the thumb springs back
/// with an ease-out-back curve, otherwise it stays at the end. Releasing
/// short of the threshold also springs back — instantly under reduced
/// motion. The track is [height] tall (values at or below 8 fall back to 8)
/// and the thumb is the height minus 8 px of padding. Announced to screen
/// readers as "Slide to TEXT" with a Ready/Loading value and a custom
/// semantics action matching [text] for non-drag users.
class SbSlideAction extends StatefulWidget {
  /// Label shown across the track, rendered uppercased.
  final String text;

  /// Runs the action; return true to leave the thumb at the end, false to
  /// spring it back. Exceptions are logged and treated as false.
  final Future<bool> Function() onSlideCompleted;

  /// Icon inside the thumb; defaults to a chevron.
  final IconData icon;

  /// Height of the track (and thumb + 8); defaults to 64 and floors at 8.
  final double height;

  const SbSlideAction({
    super.key,
    required this.text,
    required this.onSlideCompleted,
    this.icon = Icons.chevron_right_rounded,
    this.height = 64.0,
  });

  @override
  State<SbSlideAction> createState() => _SbSlideActionState();
}

class _SbSlideActionState extends State<SbSlideAction>
    with SingleTickerProviderStateMixin {
  double _dragPosition = 0.0;
  bool _isLoading = false;
  late AnimationController _animationController;
  final GlobalKey _containerKey = GlobalKey();
  double _containerWidth = 0.0;
  bool _reduceMotion = false;

  static const double _thumbPadding = 4.0;

  double get _effectiveHeight =>
      widget.height.isFinite && widget.height > 8 ? widget.height : 8.0;

  double get _thumbSize => _effectiveHeight - (_thumbPadding * 2);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animationController.addListener(() {
      setState(() {
        _dragPosition = _animationController.value;
      });
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final renderBox =
          _containerKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox != null) {
        _containerWidth = renderBox.size.width;
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (_isLoading || _containerWidth == 0.0) return;

    final maxDrag = _containerWidth - _thumbSize - (_thumbPadding * 2);
    setState(() {
      _dragPosition += details.delta.dx;
      _dragPosition = _dragPosition.clamp(0.0, maxDrag);
    });
  }

  void _onHorizontalDragCancel() {
    if (!_isLoading) _animateToZero();
  }

  Future<void> _onHorizontalDragEnd(DragEndDetails details) async {
    if (_isLoading || _containerWidth == 0.0) return;

    final maxDrag = _containerWidth - _thumbSize - (_thumbPadding * 2);

    if (_dragPosition >= maxDrag * 0.9) {
      await _complete();
    } else {
      // Did not complete slide, animate back to 0
      _animateToZero();
    }
  }

  Future<void> _complete() async {
    if (_isLoading || _containerWidth == 0.0) return;
    final maxDrag = _containerWidth - _thumbSize - (_thumbPadding * 2);
    setState(() {
      _dragPosition = maxDrag;
      _isLoading = true;
    });

    var success = false;
    try {
      success = await widget.onSlideCompleted();
    } catch (error, stack) {
      debugPrint('[SlideAction] completion failed: $error\n$stack');
    } finally {
      if (mounted) {
        if (!success) _animateToZero();
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _animateToZero() {
    if (_reduceMotion) {
      // Return the thumb without the overshoot spring.
      _animationController.value = 0.0;
      setState(() {
        _dragPosition = 0.0;
      });
      return;
    }
    _animationController.value = _dragPosition;
    _animationController.animateTo(0.0, curve: Curves.easeOutBack);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final height = _effectiveHeight;
    final thumbSize = _thumbSize;

    return Semantics(
      container: true,
      label: 'Slide to ${widget.text}',
      value: _isLoading ? 'Loading' : 'Ready',
      customSemanticsActions: {
        CustomSemanticsAction(label: widget.text): _complete,
      },
      // The label and value replace the visual text; the custom action above
      // still exposes the completion to assistive technology.
      excludeSemantics: true,
      child: Container(
        key: _containerKey,
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(SBRadius.full),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: SizedBox.expand(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background Text
              Opacity(
                opacity:
                    1.0 -
                    (_containerWidth > 0
                        ? (_dragPosition / _containerWidth).clamp(0.0, 1.0)
                        : 0.0),
                child: Text(
                  widget.text.toUpperCase(),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),

              // Draggable Thumb
              Positioned(
                left: _thumbPadding + _dragPosition,
                child: GestureDetector(
                  onHorizontalDragUpdate: _onHorizontalDragUpdate,
                  onHorizontalDragEnd: _onHorizontalDragEnd,
                  onHorizontalDragCancel: _onHorizontalDragCancel,
                  child: Container(
                    width: thumbSize,
                    height: thumbSize,
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.primary.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: _isLoading
                        ? Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : Icon(widget.icon, color: colorScheme.onPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
