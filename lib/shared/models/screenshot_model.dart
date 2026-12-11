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

  /// Category trimmed, or `'Uncategorized'` when unset.
  ///
  /// Matches [ScreenshotItem.categoryDisplay] and the analytics bucketing, so
  /// the same row never reads 'Other' in one screen and 'Uncategorized' in
  /// another.
  String get displayCategory {
    final value = category?.trim();
    return value == null || value.isEmpty ? 'Uncategorized' : value;
  }

  /// True when the screenshot was captured on the same calendar day as
  /// [other] — used to group the library by day.
  bool isOnSameDayAs(DateTime other) =>
      createdAt.year == other.year &&
      createdAt.month == other.month &&
      createdAt.day == other.day;
}

/// Presentation helpers over a batch of stored screenshots.
extension ScreenshotModelBatch on Iterable<ScreenshotModel> {
  /// Distinct categories present in this batch, trimmed and sorted.
  ///
  /// De-duplication is case-insensitive (the first spelling wins): rows
  /// enriched by older builds stored `Bills` and `bills`, which produced two
  /// chips for one bucket. Sorted case-insensitively for the same reason, so
  /// the order does not put every capitalised label before every lowercase
  /// one.
  List<String> get distinctCategories {
    final seen = <String, String>{};
    for (final model in this) {
      final category = (model.category ?? '').trim();
      if (category.isEmpty) continue;
      seen.putIfAbsent(category.toLowerCase(), () => category);
    }
    final categories = seen.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return categories;
  }

  /// How many rows still need OCR enrichment.
  int get pendingEnrichmentCount => where((model) => !model.isProcessed).length;

  /// The newest row by capture time, or null when empty.
  ScreenshotModel? get newest {
    ScreenshotModel? best;
    for (final model in this) {
      if (best == null) {
        best = model;
        continue;
      }
      final byTime = model.createdAt.compareTo(best.createdAt);
      // Same-timestamp captures (bulk imports share a timestamp) resolve to
      // the higher id, so the "newest" row never depends on iteration order.
      if (byTime > 0 || (byTime == 0 && model.id > best.id)) best = model;
    }
    return best;
  }
}
