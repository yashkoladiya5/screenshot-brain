import 'num_extensions.dart';

/// Presentation helpers on [int]: pluralisation, inclusive range checks,
/// a release-safe clamp that keeps the `int` type, and Indian-grouped rupee
/// formatting.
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

  /// Formats this integer with Indian digit grouping and a currency symbol.
  ///
  /// Example: `129900.toIndianRupees()` -> `'₹1,29,900'`,
  /// `5000.toIndianRupees(decimals: 2)` -> `'₹5,000.00'`.
  String toIndianRupees({String symbol = '₹', int decimals = 0}) =>
      formatIndianNumber(this, symbol: symbol, decimals: decimals);

}

/// Percentage and ratio helpers for counts rendered as progress values.
extension IntProgressPresentation on int {
  /// 0..1 share of [total], zero-safe.
  double ratioOf(int total) => total <= 0 ? 0 : (this / total).clamp(0.0, 1.0);

  /// Whole-number percent of [total], rounded, clamped to 0..100.
  int percentOf(int total) => (ratioOf(total) * 100).round();
}
