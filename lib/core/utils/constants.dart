/// App-wide constants that are not design tokens.
///
/// Design values (spacing, radii, durations) live in
/// `lib/core/design/tokens.dart`; this file holds the product-level limits
/// and formats that services, providers and screens must agree on.
class AppConstants {
  AppConstants._();

  static const String appName = 'Screenshot Brain';
  static const String screenshotsFolder = 'Screenshots';

  /// Minimum ML Kit confidence (0-100) before extracted text is trusted.
  static const int ocrConfidenceThreshold = 70;

  /// How many screenshots the home dashboard lists as "recent".
  static const int maxRecentScreenshots = 50;

  static const String dateFormat = 'dd MMM yyyy';
  static const String dateTimeFormat = 'dd MMM yyyy HH:mm';

  /// Longest search query the debounced searchers will run.
  ///
  /// Longer input is almost always a paste accident; truncating keeps the
  /// per-token AND matcher from scanning the whole table for nothing.
  static const int maxSearchQueryLength = 120;

  /// Upper bound for a single expense amount, in rupees.
  ///
  /// Guards against OCR reading a reference number as money: the extractor
  /// already caps digit runs, and this is the second line of defence.
  static const double maxExpenseAmount = 100000000;

  /// Allowed range for the automatic scan interval, in hours.
  static const int minScanIntervalHours = 1;
  static const int maxScanIntervalHours = 24 * 7;

  /// Truncates [text] to [maxLength] characters, backing off one code unit
  /// when the cut would split a surrogate pair (OCR/user text can contain
  /// emoji). Returns [text] unchanged when it already fits.
  static String truncateSafely(String text, int maxLength) {
    if (maxLength <= 0) return '';
    if (text.length <= maxLength) return text;
    var cut = maxLength;
    if ((text.codeUnitAt(cut - 1) & 0xFC00) == 0xD800) cut -= 1;
    return text.substring(0, cut);
  }

}
