import 'num_extensions.dart';

extension IntExtensions on int {
  /// Simple pluralization helper.
  /// Example: `1.pluralize('item')` -> "1 item"
  /// Example: `5.pluralize('item')` -> "5 items"
  String pluralize(String singular, [String? plural]) {
    final pluralWord = plural ?? '${singular}s';
    return this == 1 ? '$this $singular' : '$this $pluralWord';
  }

  /// Returns true if the integer is between [min] and [max] (inclusive).
  bool isBetween(int min, int max) {
    return this >= min && this <= max;
  }

  /// Clamps into `[min, max]`, asserting that `min <= max`.
  ///
  /// Keeps the int type (the `num` extension would widen to num):
  /// `15.coerceIn(0, 10)` -> `10`.
  int coerceIn(int min, int max) {
    assert(min <= max, 'min ($min) must not exceed max ($max)');
    // Release-safe swap: the assert is stripped, and returning `min` for a
    // reversed range produced a value above `max` (e.g. 5.coerceIn(10, 0)).
    final low = min <= max ? min : max;
    final high = min <= max ? max : min;
    if (this < low) return low;
    if (this > high) return high;
    return this;
  }

  /// True when the integer is a positive, non-zero count.
  bool get isPositive => this > 0;

  /// True when the integer is zero or negative.
  bool get isNonPositive => this <= 0;

  /// Returns this value capped at [max] (never below zero).
  int cappedAt(int max) {
    if (max < 0) return 0;
    return this < 0 ? 0 : (this > max ? max : this);
  }

  /// Formats this integer with Indian digit grouping and a currency symbol.
  ///
  /// Example: `129900.toIndianRupees()` -> `'₹1,29,900'`,
  /// `5000.toIndianRupees(decimals: 2)` -> `'₹5,000.00'`.
  String toIndianRupees({String symbol = '₹', int decimals = 0}) =>
      formatIndianNumber(this, symbol: symbol, decimals: decimals);

  /// This count as a 0..1 fraction of [total] (0 when [total] is not
  /// positive). Convenience for `LinearProgressIndicator.value`.
  ///
  /// Named `fractionOfTotal` rather than `fractionOf` because
  /// `num_extensions.dart` already defines `fractionOf` on `num`, and an
  /// `int` receiver would otherwise be ambiguous.
  double fractionOfTotal(int total) {
    if (total <= 0 || this <= 0) return 0;
    return (this / total).clamp(0.0, 1.0);
  }

  /// Rounds this value up to the next multiple of [step].
  ///
  /// `7.roundUpTo(5)` -> `10`, `10.roundUpTo(5)` -> `10`. A non-positive
  /// [step] returns the value unchanged rather than looping forever.
  int roundUpTo(int step) {
    if (step <= 0) return this;
    final remainder = this % step;
    return remainder == 0 ? this : this + (step - remainder);
  }

  /// Rounds this value down to the previous multiple of [step].
  ///
  /// `7.roundDownTo(5)` -> `5`. A non-positive [step] returns the value
  /// unchanged.
  int roundDownTo(int step) {
    if (step <= 0) return this;
    final remainder = this % step;
    return this - remainder;
  }

  /// Compact count label: `999`, `1.2k`, `3.4M`.
  ///
  /// Used for badges where the exact figure does not fit; values below 1000
  /// are rendered verbatim so small counts stay precise.
  String toCompactCount() {
    final value = abs();
    final sign = this < 0 ? '-' : '';
    if (value < 1000) return '$this';
    if (value < 1000000) {
      final thousands = value / 1000;
      final text = thousands >= 100
          ? thousands.toStringAsFixed(0)
          : thousands.toStringAsFixed(1);
      return '$sign${text.replaceAll(RegExp(r'\.0$'), '')}k';
    }
    final millions = value / 1000000;
    final text = millions >= 100
        ? millions.toStringAsFixed(0)
        : millions.toStringAsFixed(1);
    return '$sign${text.replaceAll(RegExp(r'\.0$'), '')}M';
  }

  /// An ordinal label: 1 -> `1st`, 2 -> `2nd`, 11 -> `11th`, 23 -> `23rd`.
  /// Used for ranked category leaderboards.
  String toOrdinal() {
    final value = abs();
    final mod100 = value % 100;
    if (mod100 >= 11 && mod100 <= 13) return '${this}th';
    return switch (value % 10) {
      1 => '${this}st',
      2 => '${this}nd',
      3 => '${this}rd',
      _ => '${this}th',
    };
  }

  /// Groups every three digits with separators: 1234567 -> `1,234,567`.
  /// Negative values keep their sign in front.
  String grouped({String separator = ','}) {
    final digits = abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
      buffer.write(digits[i]);
    }
    return this < 0 ? '-$buffer' : buffer.toString();
  }
}

/// Percentage and ratio helpers for counts rendered as progress values.
extension IntProgressPresentation on int {
  /// 0..1 share of [total], zero-safe.
  double ratioOf(int total) => total <= 0 ? 0 : (this / total).clamp(0.0, 1.0);

  /// Whole-number percent of [total], rounded, clamped to 0..100.
  int percentOf(int total) => (ratioOf(total) * 100).round();

  /// True when this is a small count that should be rendered as a word
  /// (`None`, `One`, `Two`) rather than a digit in prose.
  bool get isSmallCount => this >= 0 && this <= 2;
}
