/// Record of a duration split into non-negative h/m/s components.
typedef HoursMinutesSeconds = ({int hours, int minutes, int seconds});

extension DurationExtensions on Duration {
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

  /// Duration split into `hours`/`minutes`/`seconds` (each < 60 for the
  /// smaller units). Values are derived from `inSeconds.abs()`, so a 90-minute
  /// duration reports 1 hour, not 1 remainder-minute.
  HoursMinutesSeconds get asHoursMinutesSeconds {
    final total = inSeconds.abs();
    return (
      hours: total ~/ 3600,
      minutes: (total % 3600) ~/ 60,
      seconds: total % 60,
    );
  }

  /// True when the duration is zero or negative.
  bool get isElapsed => this <= Duration.zero;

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

  /// True when the duration is strictly positive (time still remaining).
  bool get isRemaining => this > Duration.zero;

  /// This duration rounded down to whole [unit]s.
  ///
  /// `Duration(minutes: 90).floorTo(Duration(hours: 1))` -> 1 hour. A
  /// non-positive [unit] returns the duration unchanged.
  Duration floorTo(Duration unit) {
    final unitMs = unit.inMilliseconds;
    if (unitMs <= 0) return this;
    final ms = inMilliseconds;
    final floored = (ms / unitMs).floor() * unitMs;
    return Duration(milliseconds: floored);
  }

  /// This duration rounded up to whole [unit]s.
  ///
  /// `Duration(minutes: 90).ceilTo(Duration(hours: 1))` -> 2 hours. Used for
  /// "expires in" labels that must never under-report the remaining time.
  Duration ceilTo(Duration unit) {
    final unitMs = unit.inMilliseconds;
    if (unitMs <= 0) return this;
    final ms = inMilliseconds;
    final ceiled = (ms / unitMs).ceil() * unitMs;
    return Duration(milliseconds: ceiled);
  }

  /// Countdown label: `mm:ss` under an hour, `h:mm:ss` above it.
  ///
  /// Picks the shorter form so a 45-second resend timer does not render as
  /// `00:00:45` in a narrow chip.
  String toCountdownLabel() {
    if (inHours.abs() >= 1) return toHhMmSs();
    return toMmSs();
  }

  /// Spoken-style duration with long units for toasts and settings copy:
  /// `2 hours 5 minutes`, `45 seconds`, `1 day 3 hours`.
  ///
  /// Unlike [formatDurationShort] it keeps whole-unit names and pluralizes
  /// correctly, and it never emits a trailing `0 seconds`.
  String formatDurationLong() {
    final total = inSeconds.abs();
    if (total == 0) return '0 seconds';
    final days = total ~/ 86400;
    final hours = (total % 86400) ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = total % 60;
    String unit(int value, String singular) =>
        '$value ${value == 1 ? singular : '${singular}s'}';
    final parts = <String>[
      if (days > 0) unit(days, 'day'),
      if (hours > 0) unit(hours, 'hour'),
      if (minutes > 0) unit(minutes, 'minute'),
      if (seconds > 0) unit(seconds, 'second'),
    ];
    return parts.join(' ');
  }

  /// The coarsest non-zero unit label for a duration, e.g. `3 days`,
  /// `2 hours`, `just now` for anything under a minute.
  String coarsestUnit() {
    final total = inSeconds.abs();
    if (total < 60) return 'just now';
    if (total < 3600) return '${total ~/ 60} min';
    if (total < 86400) return '${total ~/ 3600} hr';
    return '${total ~/ 86400} d';
  }

  /// True when the duration is under a minute, for "just now" thresholds.
  bool get isUnderAMinute => inSeconds.abs() < 60;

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
extension ScheduledDurationLabels on Duration {
  /// Human "in N" label for a future [this] delay: `now`, `in 3 m`,
  /// `in 2 h`, `in 4 d`.
  String get untilLabel {
    if (this <= Duration.zero) return 'now';
    if (inMinutes < 1) {
      return 'in ${inSeconds}s';
    }
    if (inHours < 1) return 'in ${inMinutes}m';
    if (inDays < 1) return 'in ${inHours}h';
    return 'in ${inDays}d';
  }

  /// True when the duration is closer to a whole-day step (>= 20 hours), so
  /// the scheduler can snap it to days.
  bool get looksLikeDayStep => this >= const Duration(hours: 20);
}
