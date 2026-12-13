import '../../../core/utils/date_extensions.dart';
import '../../../core/utils/file_extensions.dart';

class ScreenshotItem {
  final int id;
  final String filePath;
  final String? thumbnailPath;
  final String? extractedText;
  final String? category;
  final DateTime createdAt;
  final int? fileSize;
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
    this.isProcessed = false,
    this.isExpense = false,
  });

  /// Category, or the placeholder when never categorized.
  ///
  /// Trims first: a whitespace-only value used to render an empty badge here
  /// while the analytics dashboard bucketed the same row as 'Uncategorized'.
  String get categoryDisplay {
    final trimmed = (category ?? '').trim();
    return trimmed.isEmpty ? 'Uncategorized' : trimmed;
  }

  /// True when the row carries OCR text worth showing or copying.
  ///
  /// Whitespace-only extractions are common (a screenshot of a photo, a
  /// blank chat) and used to render an empty "Extracted Text" card.
  bool get hasExtractedText => (extractedText ?? '').trim().isNotEmpty;

  /// Extracted text with surrounding whitespace removed, or null when empty.
  String? get trimmedText {
    final trimmed = (extractedText ?? '').trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Number of characters of extracted text, ignoring surrounding blanks.
  int get textLength => trimmedText?.length ?? 0;

  /// True when the text is long enough to be worth collapsing behind a
  /// "Show more" toggle.
  bool get hasLongText => textLength > 160;

  /// File size in bytes, or 0 when the scan never recorded one.
  int get fileSizeBytes => fileSize ?? 0;

  /// True when the file size is known and non-zero.
  bool get hasFileSize => fileSizeBytes > 0;

  /// Whole calendar days before now, as 'Today' / 'Yesterday' / 'N days ago',
  /// falling back to the numeric date past a week.
  ///
  /// Deliberately not `now.difference(createdAt).inDays`: that counts elapsed
  /// 24-hour blocks, so a screenshot captured at 23:00 yesterday read as
  /// 'Today' for most of today, and a six-day-old capture flipped to the
  /// numeric date a day early. `dayOffsetFrom` from the shared date
  /// extensions is midnight-normalized and DST-safe.
  String get dateDisplay {
    final daysAgo = -createdAt.dayOffsetFrom(DateTime.now());
    if (daysAgo <= 0) return 'Today';
    if (daysAgo == 1) return 'Yesterday';
    if (daysAgo < 7) return '$daysAgo days ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  /// True when the row is still waiting for OCR/categorization.
  bool get isPending => !isProcessed;

  /// True when the row is processed and carries no expense.
  ///
  /// The two flags are independent columns, so a processed non-expense row is
  /// the ordinary "nothing to extract here" outcome and should not be
  /// presented as a failure.
  bool get isProcessedNonExpense => isProcessed && !isExpense;

  /// Lowercased, whitespace-collapsed search haystack for this row: OCR text,
  /// path and category. Collapsing lets a query with spaces match OCR text
  /// that was stored with line breaks, and lowercasing once keeps callers
  /// from repeating the work per keystroke.
  String get searchHaystack => [
    extractedText ?? '',
    filePath,
    category ?? '',
  ].join(' ').toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// File size rendered for a detail row, or null when unknown.
  ///
  /// Delegates to the shared formatter: the old local math rounded 512 bytes
  /// to `0 KB` and had no unit above MB.
  String? get fileSizeDisplay =>
      hasFileSize ? fileSizeBytes.toReadableFileSize() : null;

  /// Copy with selected fields replaced; used by optimistic list updates.
  ///
  /// Nullable fields keep their current value when omitted. Pass the matching
  /// `clear*` flag to set one back to null — an explicit flag is needed
  /// because `null` already means "leave unchanged" in a normal `copyWith`.
  ScreenshotItem copyWith({
    String? filePath,
    String? thumbnailPath,
    String? extractedText,
    String? category,
    DateTime? createdAt,
    int? fileSize,
    bool? isProcessed,
    bool? isExpense,
    bool clearThumbnailPath = false,
    bool clearExtractedText = false,
    bool clearCategory = false,
    bool clearFileSize = false,
  }) {
    return ScreenshotItem(
      id: id,
      filePath: filePath ?? this.filePath,
      thumbnailPath: clearThumbnailPath
          ? null
          : (thumbnailPath ?? this.thumbnailPath),
      extractedText: clearExtractedText
          ? null
          : (extractedText ?? this.extractedText),
      category: clearCategory ? null : (category ?? this.category),
      createdAt: createdAt ?? this.createdAt,
      fileSize: clearFileSize ? null : (fileSize ?? this.fileSize),
      isProcessed: isProcessed ?? this.isProcessed,
      isExpense: isExpense ?? this.isExpense,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScreenshotItem &&
          other.id == id &&
          other.filePath == filePath &&
          // OCR text, thumbnail and size are part of the row's value: leaving
          // them out made a re-scanned row compare equal to its unenriched
          // self, so Riverpod skipped the rebuild that should reveal the new
          // text and the list/detail screens kept the stale card.
          other.thumbnailPath == thumbnailPath &&
          other.extractedText == extractedText &&
          other.category == category &&
          other.createdAt == createdAt &&
          other.fileSize == fileSize &&
          other.isProcessed == isProcessed &&
          other.isExpense == isExpense;

  @override
  int get hashCode => Object.hash(
    id,
    filePath,
    thumbnailPath,
    extractedText,
    category,
    createdAt,
    fileSize,
    isProcessed,
    isExpense,
  );
}

/// OCR status filter shared by the library and category grids.
enum ScreenshotStatusFilter {
  all('All statuses'),
  processed('Processed'),
  pending('Pending');

  const ScreenshotStatusFilter(this.label);

  /// Menu / semantics label for the status.
  final String label;

  bool matches({required bool isProcessed}) => switch (this) {
    ScreenshotStatusFilter.all => true,
    ScreenshotStatusFilter.processed => isProcessed,
    ScreenshotStatusFilter.pending => !isProcessed,
  };
}

/// Ordering options offered by the library's sort menu.
///
/// The repository already returns newest-first, so [newest] is the zero-cost
/// default; the other orders are applied in memory over the same list.
enum ScreenshotSortOrder {
  newest('Newest first'),
  oldest('Oldest first'),
  largest('Largest first'),
  smallest('Smallest first');

  const ScreenshotSortOrder(this.label);

  /// Menu / semantics label for the order.
  final String label;
}

/// Returns a sorted copy of [items] in [order].
///
/// Ties always break on a second field (id, then capture time) so the grid
/// keeps a stable order instead of inheriting the repository scan order —
/// `List.sort` is not stable, and two captures from the same second would
/// otherwise swap places between rebuilds.
List<ScreenshotItem> sortScreenshotItems(
  Iterable<ScreenshotItem> items,
  ScreenshotSortOrder order,
) => sortByScreenshotOrder(
  items,
  order,
  createdAt: (item) => item.createdAt,
  id: (item) => item.id,
  fileSize: (item) => item.fileSizeBytes,
);

/// Order-agnostic core of [sortScreenshotItems], so screens that render the
/// shared `ScreenshotModel` directly (the category grid) share one ordering
/// definition instead of mapping rows into view models just to sort them.
List<T> sortByScreenshotOrder<T>(
  Iterable<T> items,
  ScreenshotSortOrder order, {
  required DateTime Function(T item) createdAt,
  required int Function(T item) id,
  required int Function(T item) fileSize,
}) {
  final sorted = items.toList(growable: false);
  sorted.sort((a, b) {
    switch (order) {
      case ScreenshotSortOrder.newest:
        final byDate = createdAt(b).compareTo(createdAt(a));
        return byDate != 0 ? byDate : id(b).compareTo(id(a));
      case ScreenshotSortOrder.oldest:
        final byDate = createdAt(a).compareTo(createdAt(b));
        return byDate != 0 ? byDate : id(a).compareTo(id(b));
      case ScreenshotSortOrder.largest:
        final bySize = fileSize(b).compareTo(fileSize(a));
        if (bySize != 0) return bySize;
        final byDate = createdAt(b).compareTo(createdAt(a));
        return byDate != 0 ? byDate : id(b).compareTo(id(a));
      case ScreenshotSortOrder.smallest:
        final bySize = fileSize(a).compareTo(fileSize(b));
        if (bySize != 0) return bySize;
        final byDate = createdAt(b).compareTo(createdAt(a));
        return byDate != 0 ? byDate : id(b).compareTo(id(a));
    }
  });
  return sorted;
}

/// Presentation helpers kept off the widget tree so list screens share one
/// definition of the row copy.
extension ScreenshotItemPresentation on ScreenshotItem {
  /// A compact chip label that names the category or flags an unprocessed row.
  String get statusChipLabel =>
      isProcessed ? categoryDisplay : 'Needs processing';

  /// True when the row should show a "new" dot: captured within the last
  /// day and never opened (approximated by an unprocessed state).
  bool get showsNewIndicator {
    final now = DateTime.now();
    return !isProcessed &&
        createdAt.year == now.year &&
        createdAt.month == now.month &&
        createdAt.day == now.day;
  }

  /// The row's secondary line: category plus a human-readable size.
  ///
  /// The size goes through the shared formatter so a row reads `1.2 MB`
  /// instead of the raw `1258291 bytes`; an unknown size is omitted rather
  /// than printing `0 bytes`.
  String get rowSubtitleLine {
    final parts = <String>[categoryDisplay];
    final size = fileSizeDisplay;
    if (size != null) parts.add(size);
    return parts.join(' · ');
  }
}

/// Bulk-selection helpers for the multi-select library mode.
extension ScreenshotSelectionTools on List<ScreenshotItem> {
  /// Total bytes of the rows whose ids are in [selected].
  int bytesForIds(Set<int> selected) {
    var bytes = 0;
    for (final item in this) {
      if (selected.contains(item.id)) bytes += item.fileSizeBytes;
    }
    return bytes;
  }

  /// Rows in [selected] that the importer flagged as expenses.
  int expenseCountForIds(Set<int> selected) =>
      where((item) => selected.contains(item.id) && item.isExpense).length;

  /// The export-friendly file names for [selected], order preserved.
  List<String> fileNamesForIds(Set<int> selected) => [
    for (final item in this)
      if (selected.contains(item.id))
        item.filePath.split(RegExp(r'[/\\]')).last,
  ];
}
