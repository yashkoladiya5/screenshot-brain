import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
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

/// Ordering contract for the processing queue: oldest first, then id
/// ascending.
///
/// The ordering has to be total: Isar timestamps keep second precision and a
/// burst of screenshots can easily share a `createdAt`. With date alone the
/// tie order can shift between runs, re-serving one row while another is
/// never picked up; `id` makes the sequence deterministic.
@visibleForTesting
int compareUnprocessedOrder(ScreenshotModel a, ScreenshotModel b) {
  final byDate = a.createdAt.compareTo(b.createdAt);
  return byDate != 0 ? byDate : a.id.compareTo(b.id);
}

/// Isar-backed store for screenshot rows.
///
/// Reads are explicitly ordered newest-first (with `id` tie-breaks), writes
/// go through `writeTxn`, single and bulk deletes also remove the expense
/// rows derived from each screenshot, and the orphan sweep removes rows whose
/// files have left the gallery together with their dependent expenses.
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
