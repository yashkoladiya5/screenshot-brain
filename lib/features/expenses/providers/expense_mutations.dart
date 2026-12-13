import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/providers/home_provider.dart';
import 'expense_provider.dart';

/// Deletes one expense row and refreshes every cache derived from it.
///
/// Lives in its own file because it is the only expense mutation that has to
/// reach across features: [homeStatsProvider] caches the dashboard payload
/// through a forced refresh instead of a watch (see its doc comment), so
/// invalidating [expenseListProvider] alone would leave the home tab serving
/// the deleted row until an unrelated scan happened to refresh it. Importing
/// the home provider here keeps that cross-feature dependency out of
/// `expense_provider.dart`, which the home provider already imports.
///
/// The derived expense providers ([expenseSnapshotProvider],
/// [expenseInsightsProvider], the total/category providers and the in-memory
/// search) all watch [expenseListProvider], so invalidating the list is enough
/// to rebuild them.
final deleteExpenseProvider = FutureProvider.autoDispose.family<void, int>((
  ref,
  id,
) async {
  final repository = ref.read(expenseRepositoryProvider);
  await repository.deleteExpense(id);
  ref.invalidate(expenseListProvider);
  ref.invalidate(homeStatsProvider);
  debugPrint('[Expenses] Deleted expense id=$id (caches invalidated)');
});
