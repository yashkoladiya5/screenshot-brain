import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import '../../../services/analytics_service.dart';
import '../../../services/database_service.dart';
import '../../../shared/models/expense_model.dart';
import '../../../shared/models/screenshot_model.dart';
import '../models/screenshot_item.dart';

/// Rows of [all] whose file path is no longer on disk.
///
/// Pure extraction of [ScreenshotRepository.deleteOrphanedScreenshots]'s
/// predicate so the sweep's selection can be tested without Isar.
@visibleForTesting
List<int> orphanedScreenshotRowIds(
  Set<String> existingFilePaths,
  Iterable<ScreenshotModel> all,
) {
  return [
    for (final model in all)
      if (!existingFilePaths.contains(model.filePath)) model.id,
  ];
}

/// Expense rows that would be stranded by deleting [deletedScreenshotIds].
///
/// An [ExpenseModel] carries only a plain `screenshotId` (no Isar backlink),
/// so deleting a screenshot does NOT cascade on its own: without this sweep
/// every dependent expense row survives and points at a screenshot that no
/// longer exists.
@visibleForTesting
List<int> orphanedExpenseRowIds(
  Set<int> deletedScreenshotIds,
  Iterable<ExpenseModel> expenses,
) {
  return [
    for (final expense in expenses)
      if (deletedScreenshotIds.contains(expense.screenshotId)) expense.id,
  ];
}

/// Ordering contract of [ScreenshotRepository.getUnprocessedScreenshots]:
/// oldest first, then id ascending.
///
/// The queue is `limit`-bounded, so the ordering has to be total: Isar
/// timestamps keep second precision and a burst of screenshots can easily
/// share a `createdAt`. With date alone the tie order (and therefore which
/// rows a `limit` page selects) can shift between runs, re-serving one row
/// while another is never picked up; `id` makes the sequence deterministic.
/// The query mirrors this with `sortByCreatedAt().thenById()`.
@visibleForTesting
int compareUnprocessedOrder(ScreenshotModel a, ScreenshotModel b) {
  final byDate = a.createdAt.compareTo(b.createdAt);
  return byDate != 0 ? byDate : a.id.compareTo(b.id);
}

/// Newest-first ordering used by the library list: capture time descending,
/// id descending for rows captured in the same second. Kept beside the
/// unprocessed comparator so both directions stay total and deterministic.
int compareNewestFirst(ScreenshotModel a, ScreenshotModel b) =>
    compareUnprocessedOrder(b, a);

/// Pure in-memory page slice for the library list's pagination.
///
/// [offset] and [limit] are clamped so a stale offset (after a delete) or a
/// non-positive limit yields an empty page instead of throwing. Used by tests
/// and the paged provider so a single helper defines the boundary rules.
@visibleForTesting
List<ScreenshotModel> pageOf(
  List<ScreenshotModel> rows, {
  int offset = 0,
  int limit = 20,
}) {
  if (limit <= 0 || offset >= rows.length) return const [];
  final start = offset < 0 ? 0 : offset;
  final end = (start + limit).clamp(start, rows.length);
  return rows.sublist(start, end);
}

class ScreenshotRepository {
  final Isar db = DatabaseService.db;

  /// All rows (or those of one [category]), newest capture first.
  ///
  /// Sorted explicitly because the gallery grid renders this order verbatim:
  /// the default `where()` order is primary-key (insertion) order, so after an
  /// incremental scan the freshly captured screenshots — which carry the
  /// largest ids but the newest `createdAt` — appeared at the *bottom* of the
  /// list, under yesterday's captures. `id` desc breaks `createdAt` ties
  /// (Isar keeps second precision) into a total order.
  Future<List<ScreenshotItem>> getAllScreenshots({String? category}) async {
    final query = db.screenshotModels.where();
    final models = await (category != null
        ? query
              .filter()
              .categoryEqualTo(category)
              .sortByCreatedAtDesc()
              .thenByIdDesc()
              .findAll()
        : query.sortByCreatedAtDesc().thenByIdDesc().findAll());
    debugPrint(
      '[ScreenshotRepo] getAllScreenshots() returning ${models.length} items (category=$category)',
    );
    return models.map(_toItem).toList();
  }

  Future<ScreenshotItem?> getScreenshotById(int id) async {
    final model = await db.screenshotModels.get(id);
    return model != null ? _toItem(model) : null;
  }

  Future<int> saveScreenshot(ScreenshotModel model) async {
    return db.writeTxn(() => db.screenshotModels.put(model));
  }

  Future<void> updateCategory(int id, String category) async {
    await db.writeTxn(() async {
      final model = await db.screenshotModels.get(id);
      if (model != null) {
        model.category = category;
        await db.screenshotModels.put(model);
      }
    });
  }

  Future<void> updateExtractedText(int id, String text) async {
    await db.writeTxn(() async {
      final model = await db.screenshotModels.get(id);
      if (model != null) {
        model.extractedText = text;
        model.isProcessed = true;
        await db.screenshotModels.put(model);
      }
    });
  }

  Future<void> markAsExpense(int id, bool isExpense) async {
    await db.writeTxn(() async {
      final model = await db.screenshotModels.get(id);
      if (model != null) {
        model.isExpense = isExpense;
        await db.screenshotModels.put(model);
      }
    });
  }

  /// Deletes one screenshot row and the expense rows derived from it.
  ///
  /// `ExpenseModel.screenshotId` is a plain id with no Isar backlink, so the
  /// dependent rows do not cascade automatically; deleting the screenshot
  /// without them strands expenses that reference a missing row. Doing the
  /// sweep inside this method keeps the repository's contract sound even when
  /// a caller bypasses the provider-level cascade.
  Future<void> deleteScreenshot(int id) async {
    await db.writeTxn(() async {
      await db.expenseModels.filter().screenshotIdEqualTo(id).deleteAll();
      await db.screenshotModels.delete(id);
    });
  }

  /// Deletes several screenshots (and their linked expense rows) in one
  /// transaction, so a bulk delete can never leave half the selection removed
  /// when the database fails midway.
  Future<void> deleteScreenshots(Iterable<int> ids) async {
    final idSet = ids.toSet();
    if (idSet.isEmpty) return;
    await db.writeTxn(() async {
      for (final id in idSet) {
        await db.expenseModels.filter().screenshotIdEqualTo(id).deleteAll();
        await db.screenshotModels.delete(id);
      }
    });
  }

  Future<List<ScreenshotItem>> searchScreenshots(String query) async {
    // Trim and collapse the query before deciding it is empty: a cleared
    // field that still held "   " used to search for a literal space and
    // hide every row without one. Collapsing also keeps a pasted multi-line
    // query matching OCR text that was stored with line breaks.
    final normalized = query.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    if (normalized.isEmpty) return getAllScreenshots();
    final all = await getAllScreenshots();
    return all.where((item) {
      return item.categoryDisplay.toLowerCase().contains(normalized) ||
          item.searchHaystack.contains(normalized) ||
          item.filePath.toLowerCase().contains(normalized);
    }).toList();
  }

  Future<int> getScreenshotCount() async {
    return await db.screenshotModels.count();
  }

  /// Case-insensitive substring search restricted to [extractedText].
  Future<List<ScreenshotItem>> searchExtractedText(String query) async {
    if (query.trim().isEmpty) return const [];
    final models = await db.screenshotModels
        .filter()
        .extractedTextContains(query.trim(), caseSensitive: false)
        .findAll();
    return models.map(_toItem).toList();
  }

  /// All screenshots with the given [category].
  Future<List<ScreenshotItem>> getScreenshotsByCategory(String category) async {
    final models = await db.screenshotModels
        .filter()
        .categoryEqualTo(category)
        .findAll();
    return models.map(_toItem).toList();
  }

  /// Screenshots whose [ScreenshotModel.createdAt] falls inside
  /// `[start, end]` (inclusive).
  Future<List<ScreenshotItem>> getScreenshotsInRange(
    DateTime start,
    DateTime end,
  ) async {
    final models = await db.screenshotModels
        .filter()
        .createdAtBetween(start, end)
        .findAll();
    return models.map(_toItem).toList();
  }

  /// Queue of screenshots that still need OCR/categorization processing.
  ///
  /// Sorted oldest first with `id` as a stable secondary key (see
  /// [compareUnprocessedOrder]): the limit means a total order decides which
  /// tied rows make the cut. `isProcessed` is a non-nullable Isar bool, so
  /// `EqualTo(false)` cannot miss NULL rows — there is no NULL state to miss.
  Future<List<ScreenshotItem>> getUnprocessedScreenshots({int? limit}) async {
    // Isar's `limit` rejects a negative count; a caller deriving the page
    // size from an empty viewport can compute 0 or less, so return an empty
    // page instead of throwing.
    if (limit != null && limit <= 0) return const [];
    final query = db.screenshotModels
        .filter()
        .isProcessedEqualTo(false)
        .sortByCreatedAt()
        .thenById();
    final models = limit != null
        ? await query.limit(limit).findAll()
        : await query.findAll();
    return models.map(_toItem).toList();
  }

  /// Monthly upload counts for a dashboard, between [from] and [to]
  /// (inclusive, month granularity). Months without uploads are returned
  /// as zero-count buckets (gap filling delegated to [AnalyticsService]).
  Future<List<MonthlyBucket>> getMonthlyCounts({
    required DateTime from,
    DateTime? to,
  }) async {
    final models = await db.screenshotModels.where().findAll();
    return AnalyticsService.monthlyScreenshotSeries(models, from: from, to: to);
  }

  /// Deletes screenshot rows whose file path is not present in
  /// [existingFilePaths], plus the expense rows derived from them — the bulk
  /// `deleteAll` does not cascade, so without the second sweep the orphan
  /// cleanup would simply trade orphaned screenshots for orphaned expenses.
  /// Accepting the existing-paths set as a parameter keeps this method free
  /// of filesystem/plugin dependencies and testable.
  /// Returns the number of orphaned screenshot rows deleted.
  Future<int> deleteOrphanedScreenshots(Set<String> existingFilePaths) async {
    final all = await db.screenshotModels.where().findAll();
    final orphanIds = orphanedScreenshotRowIds(existingFilePaths, all);
    if (orphanIds.isEmpty) return 0;
    await db.writeTxn(() async {
      await db.screenshotModels.deleteAll(orphanIds);
      final expenses = await db.expenseModels.where().findAll();
      final expenseIds = orphanedExpenseRowIds(orphanIds.toSet(), expenses);
      if (expenseIds.isNotEmpty) {
        await db.expenseModels.deleteAll(expenseIds);
      }
    });
    debugPrint(
      '[ScreenshotRepo] deleteOrphanedScreenshots() removed '
      '${orphanIds.length} rows and cascaded their expense rows',
    );
    return orphanIds.length;
  }

  /// Screenshots captured on the calendar day of [day], newest first.
  ///
  /// The window is widened to the last microsecond of the day: Isar's
  /// `between` is inclusive on both ends, so a `23:59:59` bound would drop
  /// anything captured in the final second.
  Future<List<ScreenshotItem>> getScreenshotsForDay(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day, 23, 59, 59, 999, 999);
    final models = await db.screenshotModels
        .filter()
        .createdAtBetween(start, end)
        .sortByCreatedAtDesc()
        .thenByIdDesc()
        .findAll();
    return models.map(_toItem).toList();
  }

  /// Number of screenshots that still need OCR/categorization processing.
  ///
  /// Mirrors [getUnprocessedScreenshots]'s filter without materialising the
  /// rows, so a badge can poll it cheaply.
  Future<int> getUnprocessedCount() async {
    return db.screenshotModels.filter().isProcessedEqualTo(false).count();
  }

  /// Screenshots that carry extracted text, newest first.
  ///
  /// `extractedTextIsNull()` is checked explicitly because Isar's
  /// `isNotEmpty` on a nullable string does not exclude NULL rows on every
  /// platform; the two filters together keep the result to rows that would
  /// actually render a preview.
  Future<List<ScreenshotItem>> getScreenshotsWithText() async {
    final models = await db.screenshotModels
        .filter()
        .extractedTextIsNotNull()
        .and()
        .extractedTextIsNotEmpty()
        .sortByCreatedAtDesc()
        .thenByIdDesc()
        .findAll();
    return models.map(_toItem).toList();
  }

  ScreenshotItem _toItem(ScreenshotModel model) {
    return ScreenshotItem(
      id: model.id,
      filePath: model.filePath,
      thumbnailPath: model.thumbnailPath,
      extractedText: model.extractedText,
      category: model.category,
      createdAt: model.createdAt,
      fileSize: model.fileSize,
      isProcessed: model.isProcessed,
      isExpense: model.isExpense,
    );
  }
}
