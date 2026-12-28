
/// Record of a duration split into non-negative h/m/s components.
typedef HoursMinutesSeconds = ({int hours, int minutes, int seconds});

extension DurationExtensions on Duration {

  /// Record of a duration split into non-negative h/m/s components.
  HoursMinutesSeconds get asHoursMinutesSeconds {
    final abs = inSeconds.abs();
    return (
      hours: abs ~/ 3600,
      minutes: (abs % 3600) ~/ 60,
      seconds: abs % 60,
    );
  }
  /// Formats the duration into a readable `mm:ss` string (e.g., 04:05).
  /// Values are taken from the absolute duration: Dart's `remainder()`
  /// keeps the dividend's sign, so an un-`abs()`ed negative duration used
  /// to render as "-4:-5" with stray minus signs.
  String toMmSs() {
    final minutes = inMinutes.abs().remainder(60).toString().padLeft(2, '0');
    final seconds = inSeconds.abs().remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Formats the duration into a readable `hh:mm:ss` string. Uses the
  /// absolute value like [toMmSs] (e.g. -1h -2m -3s renders `01:02:03`).
  String toHhMmSs() {
    final hours = inHours.abs().toString().padLeft(2, '0');
    final minutes = inMinutes.abs().remainder(60).toString().padLeft(2, '0');
    final seconds = inSeconds.abs().remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  /// Compact spoken-style duration: `1h 5m`, `45m`, `9s`, `2d 3h`.
  /// Zero-valued units are omitted; the zero duration renders as `0s`.
  /// Negative durations are formatted from their absolute value.
  String formatDurationShort() {
    final total = inSeconds.abs();
    if (total == 0) return '0s';
    final days = total ~/ 86400;
    final hours = (total % 86400) ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = total % 60;
    final parts = <String>[];
    if (days > 0) parts.add('${days}d');
    if (hours > 0) parts.add('${hours}h');
    if (minutes > 0) parts.add('${minutes}m');
    if (seconds > 0 || parts.isEmpty) parts.add('${seconds}s');
    return parts.join(' ');
  }

  /// Remaining time as a 0..1 fraction of [total], clamped so a finished
  /// countdown reports 0 and an overrun never exceeds 1.
  double progressOf(Duration total) {
    final totalMs = total.inMilliseconds;
    if (totalMs <= 0) return 0;
    return (inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  /// Constrains this duration to the inclusive range [lower]..[upper].
  /// Assumes [lower] <= [upper]; swaps defensively otherwise.
  Duration clamp(Duration lower, Duration upper) {
    final lo = lower <= upper ? lower : upper;
    final hi = lower <= upper ? upper : lower;
    if (this < lo) return lo;
    if (this > hi) return hi;
    return this;
  }

  /// This duration scaled by [factor], clamped at zero so a negative factor
  /// cannot produce a nonsensical negative delay.
  Duration scaled(double factor) {
    if (!factor.isFinite || factor <= 0) return Duration.zero;
    final scaledMicros = inMicroseconds * factor;
    // `round()` throws for Infinity and Duration's constructor rejects a
    // value outside the 64-bit microsecond range, so a huge animation speed
    // multiplier used to crash instead of clamping.
    if (!scaledMicros.isFinite || scaledMicros.abs() > 9e18) {
      return Duration.zero;
    }
    return Duration(microseconds: scaledMicros.round());
  }
}

/// Delay and countdown helpers for scheduled rescans.
