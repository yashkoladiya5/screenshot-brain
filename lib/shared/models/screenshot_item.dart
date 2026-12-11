import '../../core/utils/date_extensions.dart';
import '../../core/utils/file_extensions.dart';
import 'screenshot_model.dart';

/// Lifecycle state of a persisted screenshot, derived from the raw boolean
/// flags stored on [ScreenshotModel].
enum ScreenshotStatus {
  /// Row exists but OCR/text extraction has not completed.
  pending,

  /// Text extracted and categorized; not recognised as an expense.
  processed,

  /// Text extracted and the screenshot was classified as an expense.
  expense;

  /// Human label for chips / list subtitles.
  String get label {
    switch (this) {
      case ScreenshotStatus.pending:
        return 'Pending';
      case ScreenshotStatus.processed:
        return 'Processed';
      case ScreenshotStatus.expense:
        return 'Expense';
    }
  }

  bool get isPending => this == ScreenshotStatus.pending;

  /// Whether OCR still has to run for this row.
  bool get needsProcessing => this == ScreenshotStatus.pending;

  bool get isExpense => this == ScreenshotStatus.expense;
}

/// Immutable, UI-facing view model for a screenshot row.
///
/// Built from a persisted [ScreenshotModel] via [ScreenshotItem.fromModel];
/// safe to construct directly in widget tests and previews. Formatting is
/// delegated to the app's shared extensions ([DateTimeExtensions],
/// [FileSizeExtensions], [ScreenshotPathExtensions]) instead of hand-rolled
/// `DateFormat` patterns sprinkled through the UI.
class ScreenshotItem {
  final int id;
  final String filePath;
  final String? thumbnailPath;
  final String? extractedText;
  final String? category;
  final DateTime createdAt;
  final int? fileSize;
  final int? width;
  final int? height;
  final bool isProcessed;
  final bool isExpense;

  const ScreenshotItem({
    required this.id,
    required this.filePath,
    this.thumbnailPath,
    this.extractedText,
    this.category,
    required this.createdAt,
    this.fileSize,
    this.width,
    this.height,
    this.isProcessed = false,
    this.isExpense = false,
  });

  /// Projects a persisted [ScreenshotModel] onto the view model.
  ///
  /// `filePath` and `createdAt` are `late` on the model; callers that build
  /// models without setting them get a defensive default instead of a
  /// `LateInitializationError` leaking into the UI layer.
  factory ScreenshotItem.fromModel(ScreenshotModel model) {
    return ScreenshotItem(
      id: model.id,
      filePath: _safe(() => model.filePath) ?? '',
      thumbnailPath: model.thumbnailPath,
      extractedText: model.extractedText,
      category: model.category,
      createdAt:
          _safe(() => model.createdAt) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      fileSize: model.fileSize,
      width: model.width,
      height: model.height,
      isProcessed: model.isProcessed,
      isExpense: model.isExpense,
    );
  }

  /// Reads a possibly-uninitialized `late` field without letting a
  /// `LateInitializationError` escape into the UI layer.
  static T? _safe<T>(T Function() read) {
    try {
      return read();
    } on Error {
      return null;
    }
  }

  /// Derived processing state.
  ScreenshotStatus get status {
    if (isExpense) return ScreenshotStatus.expense;
    if (isProcessed) return ScreenshotStatus.processed;
    return ScreenshotStatus.pending;
  }

  String get statusLabel => status.label;

  /// Category, or a placeholder when the screenshot was never categorized.
  ///
  /// Whitespace-only values fall back to the placeholder and padded values
  /// are trimmed, matching `ExpenseItem.categoryDisplay` and the
  /// `AnalyticsService` bucketing so the same value never renders blank in
  /// one place and 'Uncategorized' in another.
  String get categoryDisplay {
    final trimmed = (category ?? '').trim();
    return trimmed.isEmpty ? 'Uncategorized' : trimmed;
  }

  /// Lower-cased extension of [filePath] ('' when there is none).
  String get fileExtension => filePath.fileExtension;

  /// Whether the stored file carries an extension the importer accepts.
  bool get isSupportedImage => filePath.isAllowedImageExtension;

  /// Base name of [filePath], stripped of any directory separators.
  String get fileName {
    final normalized = filePath.replaceAll(r'\', '/');
    final base = normalized.substring(normalized.lastIndexOf('/') + 1);
    return base.isEmpty ? filePath : base;
  }

  /// '1.2 MB' style size, or a placeholder when the stat was never recorded.
  ///
  /// Zero/negative sizes render as '0 B' (the shared formatter's own
  /// behaviour) rather than crashing the row.
  String get fileSizeDisplay {
    final size = fileSize;
    if (size == null) return 'Unknown size';
    return size.toReadableFileSize();
  }

  /// Pixel dimensions ('1080×2400'), or '—' when unmeasured/nonsensical.
  String get dimensionsDisplay {
    final w = width;
    final h = height;
    if (w == null || h == null || w <= 0 || h <= 0) return '—';
    return '$w×$h';
  }

  /// Relative capture time including the clock ('Today at 4:30 PM').
  String get dateDisplay => createdAt.toRelativeString();

  /// Same as [dateDisplay] pinned to [reference] (for deterministic tests
  /// and "as of" exports).
  String dateDisplayAgainst(DateTime reference) =>
      createdAt.toRelativeString(reference: reference);

  /// Plain 'Oct 24, 2023' rendering for tables and accessibility labels.
  String get standardDateDisplay => createdAt.toStandardFormat();

  /// Single-line preview of the OCR text, whitespace-collapsed.
  /// Returns null when there is nothing meaningful to show.
  String? get textPreview {
    final collapsed = (extractedText ?? '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (collapsed.isEmpty) return null;
    if (collapsed.length <= 80) return collapsed;
    // Back off one code unit when the cut lands on the high half of a
    // surrogate pair — OCR text from chats and receipts is emoji-heavy, and a
    // dangling low surrogate renders as '?' at the end of the preview.
    var cut = 80;
    if ((collapsed.codeUnitAt(cut - 1) & 0xFC00) == 0xD800) cut -= 1;
    return '${collapsed.substring(0, cut)}…';
  }

  /// True when OCR produced any non-whitespace text.
  bool get hasExtractedText =>
      (extractedText ?? '').replaceAll(RegExp(r'\s+'), '').isNotEmpty;

  /// True when the row has a thumbnail that can be rendered.
  bool get hasThumbnail => (thumbnailPath ?? '').trim().isNotEmpty;

  /// Path to render in a list tile: the thumbnail when present, otherwise
  /// the full-size file. Never null, so tiles need no fallback branch.
  String get displayPath => hasThumbnail ? thumbnailPath! : filePath;

  /// Aspect ratio of the capture, or null when unmeasured. Guards against
  /// zero/negative dimensions that would make `AspectRatio` throw.
  double? get aspectRatio {
    final w = width;
    final h = height;
    if (w == null || h == null || w <= 0 || h <= 0) return null;
    return w / h;
  }

  /// True when the capture is taller than it is wide (phone screenshot).
  bool get isPortrait {
    final ratio = aspectRatio;
    return ratio != null && ratio < 1;
  }

  /// True when the screenshot was captured on the same calendar day as
  /// [reference] (defaults to now).
  bool isFromDay(DateTime reference) =>
      createdAt.year == reference.year &&
      createdAt.month == reference.month &&
      createdAt.day == reference.day;

  /// A filename-derived title: the stored base name without its extension,
  /// underscores and hyphens turned into spaces and whitespace collapsed, so
  /// `Screenshot_2025-03-04 UPI.png` reads `Screenshot 2025 03 04 UPI`.
  String get titleDisplay {
    final base = fileName;
    final dot = base.lastIndexOf('.');
    final stem = dot > 0 ? base.substring(0, dot) : base;
    final spaced = stem.replaceAll(RegExp(r'[_\-]+'), ' ').trim();
    return spaced.replaceAll(RegExp(r'\s+'), ' ');
  }

  /// True when the row is a candidate for re-processing: stored but never
  /// enriched, i.e. processed flag false and no OCR text captured.
  bool get needsEnrichment => !isProcessed || !hasExtractedText;

  /// A 0..1 completeness score across the data points the app shows: has
  /// text, has a real category (not `Uncategorized`), has dimensions and
  /// has a file size. Drives the quality ring on the detail screen.
  double get dataCompleteness {
    var filled = 0;
    if (hasExtractedText) filled++;
    if ((category ?? '').trim().isNotEmpty) filled++;
    if (dimensionsDisplay != '—') filled++;
    if (fileSize != null && fileSize! > 0) filled++;
    return filled / 4;
  }

  /// True when the screenshot was captured in the same calendar month as
  /// [reference] (defaults to now).
  bool isFromMonth(DateTime reference) =>
      createdAt.year == reference.year && createdAt.month == reference.month;

  /// True when [query] appears (case-insensitively) in the OCR text, file
  /// name or category. The screen can then highlight matches without a second
  /// lowercasing pass; an empty query matches everything.
  bool matchesQuery(String query) {
    final needle = query.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (needle.isEmpty) return true;
    return searchHaystack.contains(needle);
  }

  /// A compact two-part subtitle for list rows: `Category · 1.2 MB`, with
  /// the size dropped when it was never recorded so rows stay even.
  String get subtitleDisplay {
    final parts = <String>[categoryDisplay];
    if (fileSize != null) parts.add(fileSizeDisplay);
    return parts.join(' · ');
  }

  /// True when the image is unusually tall (aspect ratio below [threshold]),
  /// which the viewer uses to switch to fit-width instead of fit-screen.
  bool isTall({double threshold = 0.4}) {
    final ratio = aspectRatio;
    return ratio != null && ratio < threshold;
  }

  /// Search haystack for this row: OCR text, file name and category joined,
  /// whitespace-collapsed and lowercased once, so callers do not rebuild it
  /// per keystroke. Collapsing is what lets a two-word query match text that
  /// OCR wrapped across lines (`"Big\nBasket"` used to miss `"big basket"`).
  String get searchHaystack => [
    extractedText ?? '',
    fileName,
    category ?? '',
  ].join(' ').toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  ScreenshotItem copyWith({
    int? id,
    String? filePath,
    String? thumbnailPath,
    String? extractedText,
    String? category,
    DateTime? createdAt,
    int? fileSize,
    int? width,
    int? height,
    bool? isProcessed,
    bool? isExpense,
  }) {
    return ScreenshotItem(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      extractedText: extractedText ?? this.extractedText,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      fileSize: fileSize ?? this.fileSize,
      width: width ?? this.width,
      height: height ?? this.height,
      isProcessed: isProcessed ?? this.isProcessed,
      isExpense: isExpense ?? this.isExpense,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScreenshotItem &&
        other.id == id &&
        other.filePath == filePath &&
        other.thumbnailPath == thumbnailPath &&
        other.extractedText == extractedText &&
        other.category == category &&
        other.createdAt == createdAt &&
        other.fileSize == fileSize &&
        other.width == width &&
        other.height == height &&
        other.isProcessed == isProcessed &&
        other.isExpense == isExpense;
  }

  @override
  int get hashCode => Object.hash(
    id,
    filePath,
    thumbnailPath,
    extractedText,
    category,
    createdAt,
    fileSize,
    width,
    height,
    isProcessed,
    isExpense,
  );

  @override
  String toString() =>
      'ScreenshotItem(id: $id, filePath: $filePath, category: $category, '
      'createdAt: $createdAt, status: ${status.name})';
}
