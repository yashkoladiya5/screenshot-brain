import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// A pendulum-wave loader: N ideal pendulums whose lengths are tuned so
/// that in one common cycle the i-th completes exactly `baseSwings + i`
/// full oscillations.
///
/// This is the real demo-hall pendulum wave. For small angles a pendulum
/// of length L oscillates with period `T = 2π sqrt(L/g)`, so the required
/// lengths follow `L_i = g * (cycle / (2π n_i))^2`, i.e.
///
/// ```
/// L_i = L_max * (n_min / n_i)^2      with n_i = baseSwings + i
/// theta_i(t) = A * cos(2π n_i t / cycle)
/// ```
///
/// Because every angle is a closed-form solution of the harmonic oscillator
/// (no numerical integration, no timer prop-switching), the ensemble is
/// exactly periodic: at `t = cycle` every bob is back at its release
/// angle, and between those instants the chain self-assembles into
/// travelling and standing wave patterns before re-phasing.
///
/// Each bob is a real positioned widget keyed `ValueKey('sb-pwl-bob-<i>')`
/// so geometry can be asserted in tests.
class SbPendulumWaveLoader extends StatefulWidget {
  const SbPendulumWaveLoader({
    super.key,
    this.width = 300.0,
    this.height = 200.0,
    this.count = 10,
    this.baseSwings = 8,
    this.cycle = const Duration(milliseconds: 2000),
    this.amplitudeRadians = 0.45,
    this.bobRadius = 8.0,
    this.timeScale = 1.0,
    this.stringColor = const Color(0xFF90A4AE),
    this.bobColor = const Color(0xFFFFCA28),
    this.barColor = const Color(0xFF546E7A),
    this.semanticLabel = 'Loading animation',
  });

  /// Stage size.
  final double width;
  final double height;

  /// Number of pendulums.
  final int count;

  /// Oscillations completed per cycle by the *longest* pendulum; pendulum
  /// i completes `baseSwings + i`.
  final int baseSwings;

  /// Common re-phasing cycle.
  final Duration cycle;

  /// Release amplitude, in radians (kept < ~0.5 rad so the small-angle
  /// closed form stays faithful).
  final double amplitudeRadians;

  final double bobRadius;

  /// Simulation-time multiplier.
  final double timeScale;

  final Color stringColor;
  final Color bobColor;
  final Color barColor;

  /// Accessibility label announced while the wave animates.
  final String semanticLabel;

  /// Oscillations of pendulum [index] per common cycle. Floored at one:
  /// `baseSwings: 0` made the length ratio 0/0 and every bob position NaN.
  int swingsAt(int index) => (baseSwings < 1 ? 1 : baseSwings) + index;

  /// Small-angle solution `theta_i(t)` in radians at simulation time [t]
  /// seconds.
  double angleAt(double t, int index) {
    final micros = cycle.inMicroseconds;
    if (micros <= 0 || !t.isFinite) return 0;
    final amplitude = amplitudeRadians.isFinite
        ? amplitudeRadians.clamp(-math.pi, math.pi)
        : 0.0;
    return amplitude *
        math.cos(2 * math.pi * swingsAt(index) * t / micros * 1e6);
  }

  /// Cable length of pendulum [index] in pixels, normalised so the longest
  /// one hangs to `L_max`. From `T = 2π sqrt(L/g)`:
  /// `L_i = L_max * (n_min / n_i)^2`.
  double lengthAt(int index, double lengthMax) {
    final int nMin = baseSwings;
    final double ratio = nMin / swingsAt(index);
    return lengthMax * ratio * ratio;
  }

  /// Pivot of pendulum [index], evenly spaced along the bar.
  Offset pivotAt(int index) {
    final safeCount = count < 0 ? 0 : count;
    final safeWidth = width.isFinite && width > 0 ? width : 0.0;
    final safeHeight = height.isFinite && height > 0 ? height : 0.0;
    final double spacing = safeWidth / (safeCount + 1);
    return Offset(spacing * (index + 1), safeHeight * 0.14);
  }

  /// Bob centre at simulation time [t] seconds, canvas coordinates.
  Offset bobAt(int index, double t, {double? lengthMax}) {
    final fallbackMax = height.isFinite && height > 0 ? height * 0.72 : 0.0;
    final double lMax = lengthMax ?? fallbackMax;
    final double l = lengthAt(index, lMax);
    final double theta = angleAt(t, index);
    // Screen y grows downward; the bob hangs below the pivot.
    return pivotAt(index) + Offset(l * math.sin(theta), l * math.cos(theta));
  }

  @override
  State<SbPendulumWaveLoader> createState() => _SbPendulumWaveLoaderState();
}

class _SbPendulumWaveLoaderState extends State<SbPendulumWaveLoader>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  bool _reduceMotion = false;
  Duration _lastElapsed = Duration.zero;

  /// Accumulated simulation time, seconds.
  double _t = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Freeze the ensemble at its release pose; every bob stays visible.
      if (_ticker.isActive) _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    // Closed-form solution: sample the analytic time directly so the
    // ensemble is exactly periodic (no integrator drift). The clamp only
    // guards against pathological stalls, e.g. a backgrounded app.
    double dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    dt = dt.clamp(0.0, 1 / 30);
    // A non-finite time scale from a preference/config would make every
    // angle NaN and crash the layout with non-finite offsets.
    final scale = widget.timeScale.isFinite ? widget.timeScale : 1.0;
    _t += dt * scale;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final count = widget.count < 0 ? 0 : widget.count;
    final bobRadius = widget.bobRadius.isFinite && widget.bobRadius > 0
        ? widget.bobRadius
        : 0.0;
    final label = widget.semanticLabel.trim();
    return Semantics(
      label: label.isEmpty ? null : label,
      liveRegion: true,
      child: ClipRect(
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _WavePainter(
                    loader: widget,
                    t: _t,
                    stringColor: widget.stringColor,
                    barColor: widget.barColor,
                  ),
                ),
              ),
              for (int i = 0; i < count; i++)
                Positioned(
                  left: widget.bobAt(i, _t).dx - bobRadius,
                  top: widget.bobAt(i, _t).dy - bobRadius,
                  child: IgnorePointer(
                    child: Container(
                      key: ValueKey<String>('sb-pwl-bob-$i'),
                      width: bobRadius * 2,
                      height: bobRadius * 2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.bobColor,
                        gradient: RadialGradient(
                          center: const Alignment(-0.4, -0.4),
                          colors: [
                            widget.bobColor.withValues(alpha: 0.95),
                            widget.bobColor.withValues(alpha: 0.55),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: widget.bobColor.withValues(alpha: 0.35),
                            blurRadius: 8,
                          ),
                        ],
                      ),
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

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.loader,
    required this.t,
    required this.stringColor,
    required this.barColor,
  });

  final SbPendulumWaveLoader loader;
  final double t;
  final Color stringColor;
  final Color barColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Support bar.
    final Paint bar = Paint()
      ..color = barColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.0;
    final double barY = loader.height * 0.14;
    canvas.drawLine(
      Offset(loader.width * 0.06, barY),
      Offset(loader.width * 0.94, barY),
      bar,
    );

    final Paint string = Paint()
      ..color = stringColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.2;
    for (int i = 0; i < loader.count; i++) {
      canvas.drawLine(loader.pivotAt(i), loader.bobAt(i, t), string);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.loader != loader;
  }
}
