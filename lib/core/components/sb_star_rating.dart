import 'package:flutter/material.dart';

/// An interactive star rating: [maxStars] rounded stars filled up to
/// [rating] (asserted in range and clamped at build; NaN renders as 0) with
/// a half-star clip when [allowHalfRating], cross-fading over 200 ms
/// (instant under reduced motion).
///
/// Tapping or dragging horizontally computes the rating from the pointer's
/// position across the row: rounded to the nearest half when
/// [allowHalfRating] is true, otherwise rounded up to a whole star; each
/// change reports through [onRatingChanged] with the new value. With no
/// callback the widget is display-only. [rating] changes while not dragging
/// re-seed the state, and [maxStars] is floored at 1. Colors default to
/// amber 500 and a half-alpha outline variant; a non-finite or non-positive
/// [starSize] renders as zero. Announced as [semanticLabel] (default
/// "Rating") with the value "X out of Y stars".
class SbStarRating extends StatefulWidget {
  /// Number of stars; defaults to 5 and is floored at 1.
  final int maxStars;

  /// Current rating from 0 to [maxStars] (fractional allowed); asserted in
  /// range.
  final double rating;

  /// Size of each star; defaults to 32.
  final double starSize;

  /// Called with the new rating after a tap or drag; null makes the stars
  /// display-only.
  final ValueChanged<double>? onRatingChanged;

  /// Color of filled stars; defaults to amber 500.
  final Color? activeColor;

  /// Color of empty stars; defaults to a half-alpha outline variant.
  final Color? inactiveColor;

  /// Whether half stars are selectable and rendered; defaults to true.
  final bool allowHalfRating;

  /// Optional accessibility label; defaults to `Rating`.
  final String? semanticLabel;

  const SbStarRating({
    super.key,
    this.maxStars = 5,
    required this.rating,
    this.starSize = 32.0,
    this.onRatingChanged,
    this.activeColor,
    this.inactiveColor,
    this.allowHalfRating = true,
    this.semanticLabel,
  }) : assert(rating >= 0 && rating <= maxStars);

  @override
  State<SbStarRating> createState() => _SbStarRatingState();
}

class _SbStarRatingState extends State<SbStarRating> {
  double _currentRating = 0.0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _currentRating = _clamp(widget.rating);
  }

  double _clamp(double value) {
    if (!value.isFinite) return 0;
    final max = widget.maxStars < 1 ? 1 : widget.maxStars.toDouble();
    return value.clamp(0.0, max).toDouble();
  }

  @override
  void didUpdateWidget(SbStarRating oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rating != oldWidget.rating && !_isDragging) {
      _currentRating = _clamp(widget.rating);
    }
    if (widget.maxStars != oldWidget.maxStars) {
      _currentRating = _clamp(_currentRating);
    }
  }

  void _handleInteraction(Offset localPosition) {
    if (widget.onRatingChanged == null) return;

    final RenderBox box = context.findRenderObject() as RenderBox;
    final double dx = localPosition.dx;

    // Calculate rating based on touch position relative to total width
    // We add spacing into account for more accurate touch detection
    final totalWidth = box.size.width;
    if (totalWidth <= 0) return;
    double rawRating = (dx / totalWidth) * widget.maxStars;

    rawRating = rawRating.clamp(0.0, widget.maxStars.toDouble());

    setState(() {
      if (widget.allowHalfRating) {
        // Round to nearest 0.5
        _currentRating = (rawRating * 2).round() / 2.0;
      } else {
        // Round up to nearest whole number
        _currentRating = rawRating.ceilToDouble();
      }
    });

    widget.onRatingChanged!(_currentRating);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = widget.activeColor ?? Colors.amber.shade500;
    final inactive =
        widget.inactiveColor ??
        colorScheme.outlineVariant.withValues(alpha: 0.5);
    final maxStars = widget.maxStars < 1 ? 1 : widget.maxStars;
    // The < 0 guard let NaN through (NaN < 0 is false) into the star box.
    final starSize = widget.starSize.isFinite && widget.starSize > 0
        ? widget.starSize
        : 0.0;
    final duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : const Duration(milliseconds: 200);

    final interactive = GestureDetector(
      onHorizontalDragStart: (details) {
        _isDragging = true;
        _handleInteraction(details.localPosition);
      },
      onHorizontalDragUpdate: (details) {
        _handleInteraction(details.localPosition);
      },
      onHorizontalDragEnd: (_) {
        _isDragging = false;
      },
      onTapDown: (details) {
        _handleInteraction(details.localPosition);
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(maxStars, (index) {
          final isFull = _currentRating >= index + 1;
          final isHalf =
              widget.allowHalfRating &&
              _currentRating > index &&
              _currentRating < index + 1;

          return TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0.0,
              end: isFull ? 1.0 : (isHalf ? 0.5 : 0.0),
            ),
            duration: duration,
            builder: (context, value, child) {
              return Stack(
                children: [
                  Icon(Icons.star_rounded, color: inactive, size: starSize),
                  ClipRect(
                    clipper: _HalfStarClipper(value),
                    child: Icon(
                      Icons.star_rounded,
                      color: active,
                      size: starSize,
                    ),
                  ),
                ],
              );
            },
          );
        }),
      ),
    );

    // Icon widgets exclude their glyphs from the semantics tree, so without
    // this wrapper the rating is invisible to screen readers.
    return Semantics(
      label: widget.semanticLabel ?? 'Rating',
      value: '${_currentRating.toStringAsFixed(1)} out of $maxStars stars',
      child: interactive,
    );
  }
}

class _HalfStarClipper extends CustomClipper<Rect> {
  final double widthFactor;

  _HalfStarClipper(this.widthFactor);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, 0, size.width * widthFactor, size.height);
  }

  @override
  bool shouldReclip(covariant _HalfStarClipper oldClipper) {
    return oldClipper.widthFactor != widthFactor;
  }
}
