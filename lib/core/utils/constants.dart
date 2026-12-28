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

  /// Allowed range for the automatic scan interval, in hours.
  static const int minScanIntervalHours = 1;
  static const int maxScanIntervalHours = 24 * 7;

}
