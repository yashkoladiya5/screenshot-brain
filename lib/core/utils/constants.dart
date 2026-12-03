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
  static String clampSearchQuery(String query) => query.length <=
          maxSearchQueryLength
      ? query
      : query.substring(0, maxSearchQueryLength);
}
