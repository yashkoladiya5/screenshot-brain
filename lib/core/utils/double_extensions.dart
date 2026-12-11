import 'package:intl/intl.dart';

import 'num_extensions.dart';

extension DoubleExtensions on double {
  /// Formats the double as a currency string.
  /// Example: 1234.5.toCurrencyString() -> "$1,234.50"
  String toCurrencyString({
    String locale = 'en_US',
    String symbol = '\$',
    int decimalDigits = 2,
  }) {
    return NumberFormat.currency(
      locale: locale,
      symbol: symbol,
      decimalDigits: decimalDigits.clamp(0, 20),
    ).format(isFinite ? this : 0);
  }

  /// Formats the double as a compact currency string.
  /// Example: 1500000.toCompactCurrency() -> "$1.5M"
  ///
  /// NaN/Infinity render as zero for the same reason as [toCurrencyString]:
  /// a corrupted OCR amount must not print `$NaN` in a list row.
  String toCompactCurrency({String locale = 'en_US', String symbol = '\$'}) {
    return NumberFormat.compactCurrency(
      locale: locale,
      symbol: symbol,
    ).format(isFinite ? this : 0);
  }

  /// Formats the double to a specified number of decimal places without trailing zeros.
  /// Example: 1.5000.toMaxDecimals(2) -> "1.5"
  String toMaxDecimals([int decimals = 2]) {
    // toStringAsFixed throws for a negative or >20 precision, which a stored
    // preference could easily contain. Non-finite values render as zero so a
    // stat tile never shows `NaN` after a bad OCR parse.
    String formatted = (isFinite ? this : 0.0).toStringAsFixed(
      decimals.clamp(0, 20),
    );
    if (formatted.contains('.')) {
      formatted = formatted.replaceAll(RegExp(r'0*$'), '');
      formatted = formatted.replaceAll(RegExp(r'\.$'), '');
    }
    return formatted;
  }

  /// Returns 0.0 for NaN/infinity results (common after OCR or ratio math),
  /// otherwise the value itself.
  double get orZero => isNaN || isInfinite ? 0.0 : this;

  /// Returns true if the double is between [min] and [max] (inclusive).
  bool isBetween(double min, double max) => this >= min && this <= max;

  /// Clamps into the inclusive [min]..[max] range, tolerating a reversed
  /// pair by swapping the bounds first.
  double clampedBetween(double min, double max) {
    final low = min <= max ? min : max;
    final high = min <= max ? max : min;
    if (this < low) return low;
    if (this > high) return high;
    return this;
  }

  /// Rounds to the nearest [step] (e.g. 0.25 for quarter steps). A
  /// non-positive step returns the value unchanged instead of dividing by 0.
  double roundToStep(double step) {
    if (step <= 0 || !isFinite) return this;
    return (this / step).round() * step;
  }

  /// Percentage of [total] in the 0..100 range. A non-positive or
  /// non-finite [total] returns [orElse] (default 0) so labels never print
  /// `NaN%`. Callers on a statically-`num` value get
  /// [NumExtensions.percentOf] instead, which takes the same arguments.
  double percentOf(double total, {double orElse = 0}) {
    if (total <= 0 || !total.isFinite || !isFinite) return orElse;
    return (this / total * 100).clampedBetween(0, 100);
  }

  /// `0.256` -> `'26%'`; used for share labels in the dashboards.
  String toPercentLabel({int decimals = 0}) =>
      '${percentOf(1).toStringAsFixed(decimals)}%';

  /// Formats with Indian digit grouping; doubles keep two decimals by
  /// default: `1299.5.toIndianRupees()` -> `'₹1,299.50'`.
  String toIndianRupees({String symbol = '₹', int decimals = 2}) =>
      formatIndianNumber(this, symbol: symbol, decimals: decimals);

  /// True when the value is within [epsilon] of zero, for float comparisons
  /// after OCR parsing where `0.0000001` should count as spent nothing.
  bool isEffectivelyZero({double epsilon = 1e-9}) => orZero.abs() <= epsilon;

  /// Renders `0.734` as `73%`, clamped to 0..100 so a stray OCR-derived
  /// ratio cannot print `-12%` or `NaN%`.
  String toRatioPercent({int decimals = 0}) =>
      '${(orZero.clamp(0.0, 1.0) * 100).toStringAsFixed(decimals)}%';
}

/// File-size oriented formatting that keeps byte units readable in list rows.
extension DoubleByteSizePresentation on double {
  /// This value as megabytes with one decimal, e.g. `1.5 MB`; the input is
  /// taken to be bytes when [isBytes] is true.
  String toMegabyteLabel({bool isBytes = false}) {
    final mb = (isBytes ? this / (1024 * 1024) : this).orZero;
    return '${mb.toStringAsFixed(mb >= 100 ? 0 : 1)} MB';
  }

  /// True when a stored ratio is far enough from 0 or 1 that a meaningfully
  /// partial progress bar would be drawn.
  bool get isPartialRatio => this > 0.001 && this < 0.999;
}
