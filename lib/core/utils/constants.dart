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

  /// Short month header used by timeline sections ('Oct 2023').
  static const String monthFormat = 'MMM yyyy';

  /// Clock-only format used by relative timestamps ('4:30 PM').
  static const String timeFormat = 'h:mm a';

  /// Longest free-text note the expense editor accepts.
  static const int maxNoteLength = 500;

  /// Longest merchant name accepted from OCR or manual entry.
  static const int maxMerchantLength = 120;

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

  /// Default automatic scan interval, in hours.
  static const int defaultScanIntervalHours = 24;

  /// Page size used when a list loads incrementally.
  static const int pageSize = 30;

  /// Clamps [hours] into the supported scan-interval range.
  static int clampScanInterval(int hours) =>
      hours.clamp(minScanIntervalHours, maxScanIntervalHours);

  /// True when [amount] is a plausible single expense.
  static bool isPlausibleExpenseAmount(double amount) =>
      amount.isFinite && amount >= 0 && amount <= maxExpenseAmount;

  /// Truncates a raw search query to [maxSearchQueryLength] characters.
  ///
  /// Uses [truncateSafely] so a long paste ending in an emoji cannot be cut
  /// through its surrogate pair (which would produce invalid text that the
  /// search matcher then has to carry around).
  static String clampSearchQuery(String query) =>
      truncateSafely(query, maxSearchQueryLength);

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

  /// True when [text] is within every documented note bound, so the editor
  /// can disable Save before a validator round-trip.
  static bool isNoteWithinBounds(String? text) {
    final value = (text ?? '').trim();
    return value.length <= maxNoteLength;
  }

  /// A plausible page size, clamped to 1..100, for paginated queries that
  /// accept a page size from a caller or a restored preference.
  static int clampPageSize(int size) => size.clamp(1, 100);
}
