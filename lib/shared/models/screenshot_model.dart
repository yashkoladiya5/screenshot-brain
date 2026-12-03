import 'package:isar/isar.dart';

part 'screenshot_model.g.dart';

@collection
class ScreenshotModel {
  Id id = Isar.autoIncrement;
  late String filePath;
  String? thumbnailPath;
  String? extractedText;
  String? category;
  late DateTime createdAt;
  int? fileSize;
  int? width;
  int? height;
  bool isProcessed = false;
  bool isExpense = false;

  /// True when OCR produced non-blank text for this screenshot.
  bool get hasText => (extractedText ?? '').trim().isNotEmpty;

  /// True when the row still needs an OCR pass.
  bool get needsProcessing => !isProcessed;

  /// Pixel dimensions as a `WxH` label, or `null` when either side is
  /// missing (older rows imported before dimensions were recorded).
  String? get dimensionLabel {
    final w = width;
    final h = height;
    if (w == null || h == null || w <= 0 || h <= 0) return null;
    return '${w}x$h';
  }

  /// True when the capture is taller than it is wide.
  bool get isPortrait {
    final w = width;
    final h = height;
    if (w == null || h == null || w <= 0 || h <= 0) return false;
    return h > w;
  }

  /// Category trimmed, or `'Other'` when unset.
  String get displayCategory {
    final value = category?.trim();
    return value == null || value.isEmpty ? 'Other' : value;
  }

  /// True when the screenshot was captured on the same calendar day as
  /// [other] — used to group the library by day.
  bool isOnSameDayAs(DateTime other) =>
      createdAt.year == other.year &&
      createdAt.month == other.month &&
      createdAt.day == other.day;
}
