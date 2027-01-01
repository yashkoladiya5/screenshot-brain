import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A wave-styled slider: dragging or tapping across the [width] reports the
/// clamped value through [onChanged] (clamped to [min]..[max]), with a 4 px
/// track, a thumb that grows from 8 to 12 px while dragging and a wave that
/// animates along the active track (2 s loop) only during the drag, settling
/// flat on release.
///
/// The value is re-synced from [value] when it changes externally while not
/// dragging, and clamped when the bounds change; a non-finite value falls
/// back to [min]. Input is ignored when the width is zero or non-finite, or
/// when the bounds are non-finite or inverted — the slider never divides by
/// zero. [enabled] false drops all gestures and marks the slider disabled in
/// semantics. Under reduced motion the wave does not animate while dragging.
/// [height] defaults to 60 and clamps to zero; colors default to the theme's
/// primary and surface container. Announced as a slider labelled
/// [semanticLabel] (default "Slider") with the rounded percentage, adjustable
/// in 5% steps (range/20) via semantic increase/decrease actions.
class SbWaveSlider extends StatefulWidget {
  /// Current value; clamped into [min]..[max] for display and dragging.
  final double value;

  /// Called with the new value while dragging, tapping or nudging.
  final ValueChanged<double> onChanged;

  /// Lower bound; defaults to 0.0.
  final double min;

  /// Upper bound; defaults to 100.0.
  final double max;

  /// Color of the active track and thumb; defaults to the theme's primary.
  final Color? activeColor;

  /// Color of the inactive track; defaults to the surface container.
  final Color? inactiveColor;

  /// Height of the touch area; defaults to 60 and clamps non-positive values
  /// to zero.
  final double height;

  /// Accessibility label; defaults to `Slider`.
  final String? semanticLabel;

  /// Disables dragging and taps.
  final bool enabled;

  const SbWaveSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 100.0,
    this.activeColor,
    this.inactiveColor,
    this.height = 60.0,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbWaveSlider> createState() => _SbWaveSliderState();
}

class _SbWaveSliderState extends State<SbWaveSlider>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveController;
  bool _reduceMotion = false;
  bool _isDragging = false;
  double _currentValue = 0.0;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.value.isFinite ? widget.value : widget.min;
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) _waveController.stop();
  }

  @override
  void didUpdateWidget(SbWaveSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging && widget.value != _currentValue) {
      _currentValue = widget.value.isFinite ? widget.value : widget.min;
    }
    if (widget.min != oldWidget.min || widget.max != oldWidget.max) {
      _currentValue = _currentValue.clamp(
        widget.min < widget.max ? widget.min : widget.max,
        widget.min < widget.max ? widget.max : widget.min,
      );
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  void _updateValue(double localX, double width) {
    if (!width.isFinite || width <= 0) return;
    if (!widget.min.isFinite || !widget.max.isFinite) return;
    if (widget.max <= widget.min) return;
    final double percentage = (localX / width).clamp(0.0, 1.0);
    final double newValue =
        widget.min + (percentage * (widget.max - widget.min));

    if (_currentValue != newValue) {
      setState(() {
        _currentValue = newValue;
      });
      widget.onChanged(newValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = widget.activeColor ?? theme.colorScheme.primary;
    final inactive =
        widget.inactiveColor ?? theme.colorScheme.surfaceContainerHighest;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double span = widget.max - widget.min;
        final double safeValue = _currentValue.isFinite
            ? _currentValue
            : (widget.min.isFinite ? widget.min : 0.0);
        final double percentage = !span.isFinite || span <= 0
            ? 0.0
            : ((safeValue - widget.min) / span).clamp(0.0, 1.0);
        final percentLabel = '${(percentage * 100).round()}%';
        final step = span.isFinite && span > 0 ? span / 20 : 0.0;

        return Semantics(
          slider: true,
          enabled: widget.enabled,
          label: widget.semanticLabel ?? 'Slider',
          value: percentLabel,
          increasedValue: step == 0 || !span.isFinite
              ? percentLabel
              : '${(((safeValue + step).clamp(widget.min, widget.max) - widget.min) / span * 100).round()}%',
          decreasedValue: step == 0 || !span.isFinite
              ? percentLabel
              : '${(((safeValue - step).clamp(widget.min, widget.max) - widget.min) / span * 100).round()}%',
          onIncrease: !widget.enabled || step == 0 || safeValue >= widget.max
              ? null
              : () => widget.onChanged(
                  (safeValue + step).clamp(widget.min, widget.max),
                ),
          onDecrease: !widget.enabled || step == 0 || safeValue <= widget.min
              ? null
              : () => widget.onChanged(
                  (safeValue - step).clamp(widget.min, widget.max),
                ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: widget.enabled
                ? (details) {
                    setState(() => _isDragging = true);
                    if (!_reduceMotion) _waveController.repeat();
                    _updateValue(details.localPosition.dx, width);
                  }
                : null,
            onHorizontalDragUpdate: widget.enabled
                ? (details) {
                    _updateValue(details.localPosition.dx, width);
                  }
                : null,
            onHorizontalDragEnd: widget.enabled
                ? (_) {
                    setState(() => _isDragging = false);
                    _waveController.stop();
                  }
                : null,
            onTapDown: widget.enabled
                ? (details) {
                    setState(() => _isDragging = true);
                    if (!_reduceMotion) _waveController.repeat();
                    _updateValue(details.localPosition.dx, width);
                  }
                : null,
            onTapUp: widget.enabled
                ? (_) {
                    setState(() => _isDragging = false);
                    _waveController.stop();
                  }
                : null,
            onTapCancel: widget.enabled
                ? () {
                    setState(() => _isDragging = false);
                    _waveController.stop();
                  }
                : null,
            child: SizedBox(
              height: height,
              width: width,
              child: AnimatedBuilder(
                animation: _waveController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _WaveSliderPainter(
                      percentage: percentage,
                      activeColor: active,
                      inactiveColor: inactive,
                      wavePhase: _waveController.value * math.pi * 2,
                      isDragging: _isDragging,
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveSliderPainter extends CustomPainter {
  final double percentage;
  final Color activeColor;
  final Color inactiveColor;
  final double wavePhase;
  final bool isDragging;

  _WaveSliderPainter({
    required this.percentage,
    required this.activeColor,
    required this.inactiveColor,
    required this.wavePhase,
    required this.isDragging,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double trackHeight = 4.0;
    final double thumbRadius = isDragging ? 12.0 : 8.0;

    final double centerY = size.height / 2;
    final double activeWidth = size.width * percentage;

    // Draw inactive track
    final inactivePaint = Paint()
      ..color = inactiveColor
      ..strokeWidth = trackHeight
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(activeWidth, centerY),
      Offset(size.width, centerY),
      inactivePaint,
    );

    // Draw active track (as a wave if dragging)
    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = trackHeight
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, centerY);

    if (isDragging && activeWidth > 20) {
      // Draw wave up to the thumb
      final int segments = (activeWidth / 10).floor().clamp(1, 100);
      for (int i = 0; i <= segments; i++) {
        final double x = (activeWidth / segments) * i;

        // Dampen the wave near the ends (0 and activeWidth)
        final double dampening = math.sin((x / activeWidth) * math.pi);

        // Calculate wave height
        final double waveHeight =
            math.sin((x * 0.1) + wavePhase) * 10 * dampening;

        path.lineTo(x, centerY + waveHeight);
      }
    } else {
      // Draw straight line
      path.lineTo(activeWidth, centerY);
    }

    canvas.drawPath(path, activePaint);

    // Draw Thumb
    final thumbPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(activeWidth, centerY), thumbRadius, thumbPaint);

    // Thumb inner shadow/highlight
    if (isDragging) {
      final highlightPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(activeWidth - 2, centerY - 2),
        thumbRadius * 0.4,
        highlightPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveSliderPainter oldDelegate) {
    return oldDelegate.percentage != percentage ||
        oldDelegate.wavePhase != wavePhase ||
        oldDelegate.isDragging != isDragging ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
