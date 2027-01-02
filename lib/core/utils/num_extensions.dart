import 'package:intl/intl.dart';

/// Money formats need an explicit locale: with none, intl follows the
/// ambient Intl/system locale, so the same rupee amount silently switches
/// between lakh grouping (`₹1,29,900`) and western grouping
/// (`₹129,900`) per device — and throws LocaleDataException outright for
/// locales whose data is never initialized (only `en_US` ships by default).
const _moneyLocale = 'en_US';

/// Formats [value] using Indian digit grouping: the last three digits form
/// one group, then every two digits before it (e.g. `129900` -> `1,29,900`,
/// `100000000` -> `10,00,00,000`).
///
/// [decimals] fixed fractional digits are appended when greater than zero.
/// A negative value renders the minus sign before the currency symbol.
String formatIndianNumber(num value, {String symbol = '₹', int decimals = 0}) {
  assert(decimals >= 0 && decimals <= 15, 'decimals must be between 0 and 15');
  // The assert disappears in release; clamp before `'0' * decimals` and
  // `toStringAsFixed` so a corrupted setting cannot crash a money label.
  final safeDecimals = decimals.clamp(0, 15);
  // NaN/infinity leak in from OCR results and ratio math; `toStringAsFixed`
  // throws on them, which crashed money labels. They render as zero.
  final sanitized = value is double && (value.isNaN || value.isInfinite)
      ? 0.0
      : value;
  final negative = sanitized < 0;
  final abs = sanitized.abs();
  final String text;
  if (abs is int) {
    text = safeDecimals > 0
        ? '${abs.toString()}.${'0' * safeDecimals}'
        : '$abs';
  } else {
    text = abs.toDouble().toStringAsFixed(safeDecimals);
  }
  final dotIndex = text.indexOf('.');
  final integerPart = dotIndex == -1 ? text : text.substring(0, dotIndex);
  final fractionPart = dotIndex == -1 ? '' : text.substring(dotIndex + 1);
  final grouped = _groupIndianDigits(integerPart);
  final buffer = StringBuffer();
  if (negative) buffer.write('-');
  buffer.write(symbol);
  buffer.write(grouped);
  if (fractionPart.isNotEmpty) {
    buffer
      ..write('.')
      ..write(fractionPart);
  }
  return buffer.toString();
}

/// Groups a plain integer digit string (no sign) using the Indian system.
String _groupIndianDigits(String digits) {
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  final rest = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  for (var end = rest.length; end > 0; end -= 2) {
    parts.insert(0, rest.substring(end > 2 ? end - 2 : 0, end));
  }
  return '${parts.join(',')},$last3';
}

/// General numeric helpers on [num]: currency/compact formatting, divisibility
/// (`safeDiv`), clamps (`clampTo`, `coerceIn`), decimal rounding
/// (`roundTo`), interpolation (`lerp`, `inverseLerp`, `remap`), percentage
/// rendering and [progressOf] for progress-bar values.
extension NumExtensions on num {
  /// Formats the number as currency (e.g., $1,234.56). The grouping is
  /// `en_US` unless callers outgrow the single app-wide money style.
  ///
  /// Non-finite values (NaN/Infinity from OCR or ratio math) render as zero:
  /// `NumberFormat` would otherwise print `$NaN`, which leaked into totals.
  String toCurrency([String symbol = '\$']) {
    final format = NumberFormat.currency(
      locale: _moneyLocale,
      symbol: symbol,
      decimalDigits: 2,
    );
    return format.format(isFinite ? this : 0);
  }

  /// Formats the number to a compact string (e.g., 1.2k, 3M).
  String toCompact() {
    // A NaN/infinite count (e.g. an OCR parse or a ratio) would render as
    // "NaN" in a badge; treat it as zero instead.
    if (!isFinite) return '0';
    final format = NumberFormat.compact(locale: _moneyLocale);
    return format.format(this);
  }

  /// Ensures the number is within the specified bounds.
  num clampTo(num min, num max) {
    if (this < min) return min;
    if (this > max) return max;
    return this;
  }

  /// Divides by [divisor], returning [orElse] (default `0`) instead of
  /// throwing/producing infinity when the divisor is zero.
  double safeDiv(num divisor, {double orElse = 0}) {
    if (divisor == 0 ||
        !divisor.isFinite ||
        !isFinite ||
        isNaN ||
        divisor.isNaN) {
      return orElse;
    }
    return this / divisor;
  }

  /// Clamps into `[min, max]`, asserting that `min <= max`.
  ///
  /// Unlike [clampTo], misuse of bounds fails fast in debug builds. Release
  /// builds keep the same swap the int extension uses, so a reversed pair
  /// never returns a value outside the caller's intended interval.
  num coerceIn(num min, num max) {
    assert(min <= max, 'min ($min) must not exceed max ($max)');
    final low = min <= max ? min : max;
    final high = min <= max ? max : min;
    if (this < low) return low;
    if (this > high) return high;
    return this;
  }

  /// Rounds to [decimals] places (0..15).
  ///
  /// Delegates to `toStringAsFixed`, the same decimal rounding the Dart
  /// number formatter uses. The classic `(x * 10^n).round() / 10^n` trick
  /// drifts because the multiplication is lossy: `2.675` is stored just
  /// below the tie, so the naive trick wrongly yields `2.68` while
  /// `roundTo(2)` correctly yields `2.67`. Exact decimal ties follow
  /// `toStringAsFixed` (e.g. `0.145.roundTo(2) == 0.14`,
  /// `2.5.roundTo(0) == 3.0`).
  double roundTo(int decimals) {
    assert(
      decimals >= 0 && decimals <= 15,
      'decimals must be between 0 and 15',
    );
    // Assertions vanish in release builds; `toStringAsFixed` throws for a
    // negative or >20 precision, so clamp before formatting.
    final safeDecimals = decimals.clamp(0, 15);
    final value = toDouble();
    // NaN/Infinity round-trip through toStringAsFixed/double.parse unchanged;
    // callers fold rounded money and chart values assuming a finite result.
    if (!value.isFinite) return 0.0;
    return double.parse(value.toStringAsFixed(safeDecimals));
  }

  /// Linear interpolation towards [to] by factor [t] (typically 0..1,
  /// values outside that range overshoot on purpose, e.g. elastic easing).
  double lerp(num to, double t) => (this + (to - this) * t).toDouble();

  /// Inverse lerp: where does `this` sit inside `[rangeStart, rangeEnd]`.
  /// Returns 0 at [rangeStart], 1 at [rangeEnd]; may go outside [0, 1].
  ///
  /// A zero-width or non-finite range resolves to 0 instead of dividing by
  /// zero: asserts are stripped in release builds, and an infinity here
  /// propagated into animation offsets and chart geometry.
  double inverseLerp(num rangeStart, num rangeEnd) {
    assert(rangeStart != rangeEnd, 'inverseLerp requires a non-empty range');
    final span = rangeEnd - rangeStart;
    if (span == 0 || !span.isFinite || !rangeStart.isFinite) return 0;
    return ((this - rangeStart) / span).toDouble();
  }

  /// Maps from the input range `[inMin, inMax]` into `[outMin, outMax]`.
  double remap(num inMin, num inMax, num outMin, num outMax) =>
      (outMin + (outMax - outMin) * inverseLerp(inMin, inMax)).toDouble();

  /// This value as a percentage of [total]; [orElse] (default `0`) when
  /// [total] is zero. Example: `30.percentOf(120)` -> `25.0`.
  double percentOf(num total, {double orElse = 0}) {
    // Mirrors DoubleExtensions.percentOf: a negative total is not a base,
    // and dividing by it used to emit a negative percentage.
    if (total <= 0 || !total.isFinite || !isFinite) return orElse;
    return (this / total * 100).toDouble();
  }

  /// Formats as a percentage with [decimals] places, e.g. `0.256` ->
  /// `'25.6%'`. Non-finite values and finite values that overflow when scaled
  /// render as `'0%'`.
  String toPercentString({int decimals = 0}) {
    assert(
      decimals >= 0 && decimals <= 15,
      'decimals must be between 0 and 15',
    );
    final safeDecimals = decimals.clamp(0, 15);
    final percentage = this * 100;
    if (!percentage.isFinite) return '0%';
    return '${percentage.toStringAsFixed(safeDecimals)}%';
  }

  /// Formats using Indian digit grouping with a currency symbol.
  ///
  /// Example: `(129900).toIndianRupees()` -> `'₹1,29,900'`.
  String toIndianRupees({String symbol = '₹', int decimals = 0}) =>
      formatIndianNumber(this, symbol: symbol, decimals: decimals);

  /// This number as a 0..1 progress value given a [total], clamped so a
  /// partial count can feed a progress bar directly.
  double progressOf(num total) {
    if (total <= 0 || !total.isFinite || !isFinite) return 0;
    return (this / total).clamp(0.0, 1.0);
  }
}
