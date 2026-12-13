import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/database_service.dart';
import '../../../shared/models/expense_model.dart';
import '../../../shared/models/screenshot_model.dart';

/// A read-only snapshot of what the local database currently holds.
///
/// Settings used to print the static string "Isar Local Database", which told
/// the user nothing about whether the store had opened or how much it held.
class DatabaseDiagnostics {
  const DatabaseDiagnostics({
    required this.initialized,
    required this.screenshotCount,
    required this.expenseCount,
  });

  /// False when the database has not been opened yet (or was closed).
  final bool initialized;

  /// Stored screenshot rows.
  final int screenshotCount;

  /// Stored expense rows.
  final int expenseCount;

  /// One-line summary for the settings tile.
  String get label {
    if (!initialized) return 'Local database not opened yet';
    final shots = screenshotCount == 1
        ? '1 screenshot'
        : '$screenshotCount screenshots';
    final expenses = expenseCount == 1 ? '1 expense' : '$expenseCount expenses';
    return 'Isar · $shots · $expenses';
  }
}

/// Counts rows through cheap `count()` queries instead of loading either
/// table; the settings screen only needs the totals for its diagnostics row.
///
/// Uses [DatabaseService.maybeDb] so a settings visit before the first scan
/// renders "not opened yet" rather than throwing the screen into an error
/// state — the `db` getter is intentionally throwing for data paths.
final databaseDiagnosticsProvider =
    FutureProvider.autoDispose<DatabaseDiagnostics>((ref) async {
      final db = DatabaseService.maybeDb;
      if (db == null) {
        return const DatabaseDiagnostics(
          initialized: false,
          screenshotCount: 0,
          expenseCount: 0,
        );
      }
      final screenshotCount = await db.screenshotModels.count();
      final expenseCount = await db.expenseModels.count();
      return DatabaseDiagnostics(
        initialized: true,
        screenshotCount: screenshotCount,
        expenseCount: expenseCount,
      );
    });
