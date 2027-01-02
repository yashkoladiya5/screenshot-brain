import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/expense_item.dart';
import '../providers/expense_mutations.dart';
import '../providers/expense_provider.dart';
import '../services/expense_csv_export.dart';
import '../../screenshots/providers/screenshot_provider.dart';
import '../../../core/design/tokens.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/components/sb_bottom_sheet.dart';
import '../../../core/components/sb_bottom_sheet_action.dart';
import '../../../core/components/sb_card.dart';
import '../../../core/components/sb_section_header.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/date_utils.dart' as app_dates;
import '../../../shared/models/expense_item.dart'
    show kExpenseCurrencyLocale, kExpenseCurrencySymbol;

/// Dashboard money follows the app's declared currency presentation
/// (`en_IN` lakh/crore grouping + ₹, shared with the expense models). The
/// previous locale-less `NumberFormat('#,##0.00')` resolved against the
/// device locale, so the summary tile printed '₹129.900,00' on a German
/// device while list rows on the same screen spoke the shared format.
final NumberFormat _rupeeFormat = NumberFormat.currency(
  locale: kExpenseCurrencyLocale,
  symbol: kExpenseCurrencySymbol,
  decimalDigits: 2,
);

/// Compact money for the trend bars (`₹12.5K`), same locale as the dashboard.
final NumberFormat _rupeeCompactFormat = NumberFormat.compactCurrency(
  locale: kExpenseCurrencyLocale,
  symbol: kExpenseCurrencySymbol,
  decimalDigits: 1,
);

/// English label locale pinned like the rest of the app's date labels; an
/// implicit locale localized trend labels on non-English devices.
const _labelLocale = 'en_US';
final DateFormat _monthAbbreviation = DateFormat('MMM', _labelLocale);

/// The expense dashboard route: summary totals, a zero-filled six-month
/// spending trend, category-share breakdown, top merchants, the searchable
/// recent-expenses list and CSV export.
///
/// Category and month selections filter the list in place (with a clear
/// affordance while active), and the stateful shell owns the search field,
/// sort orders and expansion toggles. Loading, error (with retry) and empty
/// states are handled inline.
class ExpenseDashboardScreen extends ConsumerStatefulWidget {
  const ExpenseDashboardScreen({super.key});

  @override
  ConsumerState<ExpenseDashboardScreen> createState() =>
      _ExpenseDashboardScreenState();
}

class _ExpenseDashboardScreenState
    extends ConsumerState<ExpenseDashboardScreen> {
  final _searchController = TextEditingController();

  /// Category selected from the breakdown, or null when unfiltered.
  String? _selectedCategory;

  /// Month selected from the spending trend, or null when unfiltered.
  DateTime? _selectedMonth;

  /// Ordering for the recent-expenses list.
  _RecentSort _recentSort = _RecentSort.newest;

  /// Ordering for search results, independent of the recent list.
  _RecentSort _searchSort = _RecentSort.newest;

  /// Whether the recent list ignores its display cap.
  bool _showAllRecent = false;

  /// Whether the top-merchants card ranks by payment count instead of spend.
  bool _merchantsByCount = false;

  /// Whether the category breakdown ranks by entry count instead of spend.
  bool _categoriesByCount = false;

  bool _exportInFlight = false;

  bool get _hasFilters => _selectedCategory != null || _selectedMonth != null;

  void _clearExpenseFilters() {
    setState(() {
      _selectedCategory = null;
      _selectedMonth = null;
      _showAllRecent = false;
    });
  }

  /// True when [expense] passes every active dashboard filter (category and
  /// month). Search and the recent list share it so the chip, the trend bar
  /// and the search field can never disagree.
  bool _matchesFilters(ExpenseItem expense) {
    final category = _selectedCategory;
    if (category != null &&
        _categoryBucket(expense) != category.toLowerCase()) {
      return false;
    }
    final month = _selectedMonth;
    if (month != null) {
      final date = expense.expenseDate ?? expense.createdAt;
      if (date.year != month.year || date.month != month.month) return false;
    }
    return true;
  }

  String get _filterLabel {
    final parts = <String>[
      ?_selectedCategory,
      if (_selectedMonth != null)
        DateFormat('MMM yyyy', _labelLocale).format(_selectedMonth!),
    ];
    return parts.isEmpty
        ? 'Recent Expenses'
        : 'Recent Expenses · ${parts.join(' · ')}';
  }

  bool _isSelectedMonth(DateTime month) {
    final selected = _selectedMonth;
    return selected != null && app_dates.DateUtils.isSameMonth(selected, month);
  }

  /// Applies `?category=` / `?month=YYYY-MM` from the route once, before the
  /// first build, so home cards can open a pre-filtered dashboard.
  bool _routeFiltersApplied = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeFiltersApplied) return;
    _routeFiltersApplied = true;
    if (GoRouter.maybeOf(context) == null) return;
    final params = GoRouterState.of(context).uri.queryParameters;
    final category = params['category']?.trim();
    if (category != null && category.isNotEmpty) {
      _selectedCategory = category;
    }
    final month = params['month']?.split('-');
    if (month != null && month.length == 2) {
      final year = int.tryParse(month[0]);
      final monthNumber = int.tryParse(month[1]);
      if (year != null &&
          monthNumber != null &&
          monthNumber >= 1 &&
          monthNumber <= 12) {
        _selectedMonth = DateTime(year, monthNumber);
      }
    }
    final search = params['search']?.trim();
    if (search != null && search.isNotEmpty) {
      // Riverpod forbids writes during didChangeDependencies, so seed the
      // field now and push the shared query after the first frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _searchController.text = search;
        _searchController.selection = TextSelection.collapsed(
          offset: search.length,
        );
        ref.read(expenseSearchQueryProvider.notifier).state = search;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _exportExpenses(
    List<ExpenseItem> expenses,
    String fileName,
  ) async {
    if (_exportInFlight) return;
    if (expenses.isEmpty) {
      _showMessage('There are no expenses to export yet.');
      return;
    }
    _exportInFlight = true;
    try {
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(buildExpenseCsvDocument(expenses), flush: true);
      await Share.shareXFiles([
        XFile(file.path),
      ], subject: 'Screenshot Brain expenses');
      if (!mounted) return;
      _showMessage(expenseCsvConfirmation(expenses));
    } catch (error, stack) {
      debugPrint('[Expenses] CSV export failed: $error\n$stack');
      if (!mounted) return;
      _showMessage('Could not export expenses.', isError: true);
    } finally {
      _exportInFlight = false;
    }
  }

  Future<void> _copySummary(ExpenseSnapshot snapshot) async {
    final categories = snapshot.byCategory.entries.toList()
      ..sort((a, b) {
        final byTotal = b.value.compareTo(a.value);
        return byTotal != 0 ? byTotal : a.key.compareTo(b.key);
      });
    final positive = categories.where((entry) => entry.value > 0);
    final top = positive.isEmpty ? null : positive.first;
    final lines = [
      'Expenses: ${snapshot.count}',
      'Total: ${_rupeeFormat.format(snapshot.total)}',
      'This month: ${_rupeeFormat.format(snapshot.monthlyTotal)}',
      if (top != null)
        'Top category: ${top.key} (${_rupeeFormat.format(top.value)})',
    ];
    try {
      await Clipboard.setData(ClipboardData(text: lines.join('\n')));
      if (!mounted) return;
      _showMessage('Expense summary copied.');
    } catch (error, stack) {
      debugPrint('[Expenses] Copy summary failed: $error\n$stack');
      if (!mounted) return;
      _showMessage('Could not copy the summary.', isError: true);
    }
  }

  Future<void> _copyCsv(List<ExpenseItem> expenses) async {
    if (expenses.isEmpty) return;
    try {
      await Clipboard.setData(
        ClipboardData(text: buildExpenseCsvDocument(expenses)),
      );
      if (!mounted) return;
      _showMessage(
        '${expenses.length} expense${expenses.length == 1 ? '' : 's'} '
        'copied as CSV.',
      );
    } catch (error, stack) {
      debugPrint('[Expenses] Copy CSV failed: $error\n$stack');
      if (!mounted) return;
      _showMessage('Could not copy the CSV.', isError: true);
    }
  }

  /// Lets the user choose the export scope instead of always dumping every
  /// row: the CSV helpers for a month and for the active search already
  /// existed, but the screen never offered them.
  Future<void> _showExportOptions(ExpenseSnapshot snapshot) async {
    if (snapshot.expenses.isEmpty) {
      _showMessage('There are no expenses to export yet.');
      return;
    }
    final now = DateTime.now();
    final monthExpenses = [
      for (final expense in snapshot.expenses)
        if (app_dates.DateUtils.isSameMonth(
          expense.expenseDate ?? expense.createdAt,
          now,
        ))
          expense,
    ];
    final query = normalizeExpenseQuery(ref.read(expenseSearchQueryProvider));
    final searchExpenses = query.isEmpty
        ? const <ExpenseItem>[]
        : snapshot.search(query);
    final viewExpenses = snapshot.expenses
        .where(_matchesFilters)
        .toList(growable: false);

    await SbBottomSheet.show<void>(
      context: context,
      title: 'Export expenses',
      child: Padding(
        padding: const EdgeInsets.all(SBSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SbBottomSheetAction(
              key: const Key('copyExpenseSummary'),
              icon: Icons.summarize_rounded,
              label: 'Copy summary',
              onTap: () => _copySummary(snapshot),
            ),
            const SizedBox(height: SBSpacing.sm),
            SbBottomSheetAction(
              key: const Key('copyExpenseCsv'),
              icon: Icons.copy_all_rounded,
              label: 'Copy CSV (${viewExpenses.length})',
              enabled: viewExpenses.isNotEmpty,
              onTap: () => _copyCsv(viewExpenses),
            ),
            const SizedBox(height: SBSpacing.sm),
            SbBottomSheetAction(
              key: const Key('exportAllExpenses'),
              icon: Icons.receipt_long_rounded,
              label: 'All expenses (${snapshot.count})',
              onTap: () =>
                  _exportExpenses(snapshot.expenses, expenseCsvFileName(now)),
            ),
            const SizedBox(height: SBSpacing.sm),
            SbBottomSheetAction(
              key: const Key('exportMonthExpenses'),
              icon: Icons.calendar_month_rounded,
              label: 'This month (${monthExpenses.length})',
              enabled: monthExpenses.isNotEmpty,
              onTap: () =>
                  _exportExpenses(monthExpenses, expenseCsvMonthFileName(now)),
            ),
            if (_hasFilters) ...[
              const SizedBox(height: SBSpacing.sm),
              SbBottomSheetAction(
                key: const Key('exportCurrentView'),
                icon: Icons.filter_alt_rounded,
                label: 'Current view (${viewExpenses.length})',
                enabled: viewExpenses.isNotEmpty,
                onTap: () => _exportExpenses(
                  viewExpenses,
                  expenseCsvFilteredFileName(
                    month: _selectedMonth,
                    category: _selectedCategory,
                  ),
                ),
              ),
            ],
            if (query.isNotEmpty) ...[
              const SizedBox(height: SBSpacing.sm),
              SbBottomSheetAction(
                key: const Key('exportSearchExpenses'),
                icon: Icons.search_rounded,
                label: 'Current search (${searchExpenses.length})',
                enabled: searchExpenses.isNotEmpty,
                onTap: () => _exportExpenses(
                  searchExpenses,
                  expenseCsvSearchFileName(now, query),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    if (isError) {
      context.showErrorSnack(message);
    } else {
      context.showSnack(message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sb = context.sb;

    // One watcher on the single-scan snapshot: total, monthly total, the
    // category breakdown, recent expenses and in-memory search all derive
    // from it — no per-section provider fan-out or extra table scans.
    final snapshotAsync = ref.watch(expenseSnapshotProvider);
    final insights = ref.watch(expenseInsightsProvider).valueOrNull;
    final searchQuery = ref.watch(expenseSearchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: [
          IconButton(
            key: const Key('expenseExportButton'),
            tooltip: 'Export CSV',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () {
              final snapshot = snapshotAsync.valueOrNull;
              if (snapshot != null) _showExportOptions(snapshot);
            },
          ),
        ],
      ),
      body: snapshotAsync.when(
        loading: () => const LoadingWidget(
          message: 'Loading expenses...',
          icon: Icons.account_balance_wallet_rounded,
        ),
        error: (error, stack) {
          // Technical detail stays in the logs (repo-wide debugPrint pattern);
          // the user sees a short, actionable sentence instead of a dump.
          debugPrint('[Expenses] Could not load expenses: $error\n$stack');
          return AppErrorWidget(
            title: 'Could not load expenses',
            message: "We couldn't load your expenses. Please try again.",
            icon: Icons.account_balance_wallet_outlined,
            onRetry: () => ref.invalidate(expenseListProvider),
          );
        },
        data: (snapshot) => RefreshIndicator(
          // `ref.invalidate` returns immediately — the spinner retracted
          // before the reload finished. Await the refreshed future so the
          // gesture actually means "I have the new numbers", and keep
          // failures in the log instead of propagating out of onRefresh.
          onRefresh: () async {
            try {
              final reloaded = ref.refresh(expenseListProvider.future);
              await reloaded;
            } catch (error, stack) {
              debugPrint('[Expenses] Pull-to-refresh failed: $error\n$stack');
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(SBSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummary(theme, snapshot),
                if (insights != null && insights.hasTrend) ...[
                  const SizedBox(height: SBSpacing.xxl),
                  const SbSectionHeader(title: 'Spending Trend'),
                  const SizedBox(height: SBSpacing.md),
                  _buildSpendingTrend(theme, sb, insights),
                ],
                if (snapshot.expenses.isNotEmpty) ...[
                  const SizedBox(height: SBSpacing.xxl),
                  const SbSectionHeader(title: 'Spending by Weekday'),
                  const SizedBox(height: SBSpacing.md),
                  _buildWeekdayBreakdown(theme, sb, snapshot),
                ],
                if (insights != null && insights.hasMerchants) ...[
                  const SizedBox(height: SBSpacing.xxl),
                  SbSectionHeader(
                    title: 'Top Merchants',
                    actionLabel: _merchantsByCount ? 'By amount' : 'By count',
                    onAction: () =>
                        setState(() => _merchantsByCount = !_merchantsByCount),
                  ),
                  const SizedBox(height: SBSpacing.md),
                  _buildTopMerchants(theme, insights),
                ],
                const SizedBox(height: SBSpacing.xxl),
                SbSectionHeader(
                  title: 'Categories',
                  actionLabel: _categoriesByCount ? 'By amount' : 'By count',
                  onAction: () =>
                      setState(() => _categoriesByCount = !_categoriesByCount),
                ),
                const SizedBox(height: SBSpacing.md),
                _buildCategoryBreakdown(theme, sb, snapshot),
                const SizedBox(height: SBSpacing.xxl),
                _buildSearchField(sb),
                const SizedBox(height: SBSpacing.lg),
                if (searchQuery.isNotEmpty)
                  _buildSearchResults(theme, snapshot)
                else
                  _buildRecentExpenses(snapshot),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummary(ThemeData theme, ExpenseSnapshot snapshot) {
    final success = AppColors.successFor(theme.brightness);
    final largest = snapshot.largestExpense;
    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1);
    var lastMonthTotal = 0.0;
    var lastMonthOverflow = false;
    for (final expense in snapshot.expenses) {
      if (!app_dates.DateUtils.isSameMonth(
        expense.expenseDate ?? expense.createdAt,
        lastMonth,
      )) {
        continue;
      }
      final amount = expense.amount;
      if (amount == null || !amount.isFinite) continue;
      final next = lastMonthTotal + amount;
      if (!next.isFinite) {
        lastMonthOverflow = true;
        break;
      }
      lastMonthTotal = next;
    }
    final rawDelta = !lastMonthOverflow && lastMonthTotal > 0
        ? (snapshot.monthlyTotal - lastMonthTotal) / lastMonthTotal * 100
        : null;
    final delta = rawDelta != null && rawDelta.isFinite ? rawDelta : null;
    return SbCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(SBSpacing.md),
            decoration: BoxDecoration(
              color: success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(SBRadius.md),
            ),
            child: Icon(
              Icons.account_balance_wallet_rounded,
              color: success,
              size: 28,
            ),
          ),
          const SizedBox(width: SBSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _rupeeFormat.format(snapshot.total),
                  style: theme.textTheme.displaySmall?.copyWith(color: success),
                  // The total is the largest number on the dashboard; an
                  // unclamped 2x scale overflowed the summary card.
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.2),
                ),
                const SizedBox(height: SBSpacing.xxs),
                Text(
                  snapshot.isEmpty
                      ? 'Total Expenses'
                      : 'Total Expenses \u2022 ${snapshot.count} '
                            '${snapshot.count == 1 ? 'entry' : 'entries'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
                if (snapshot.isNotEmpty) ...[
                  const SizedBox(height: SBSpacing.xxs),
                  Text(
                    'Avg ${_rupeeFormat.format(snapshot.total / snapshot.count)}',
                    key: const Key('expenseAverage'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (largest != null) ...[
                  const SizedBox(height: SBSpacing.xxs),
                  Tooltip(
                    message: 'Search ${largest.merchantDisplay}',
                    child: InkWell(
                      key: const Key('expenseLargestLink'),
                      borderRadius: BorderRadius.circular(SBRadius.xs),
                      onTap: () => _searchFor(largest.merchantDisplay),
                      child: Text(
                        'Largest ${largest.merchantDisplay} · '
                        '${largest.amountDisplay}',
                        key: const Key('expenseLargest'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            width: 1,
            height: 48,
            color: theme.colorScheme.outlineVariant,
          ),
          const SizedBox(width: SBSpacing.lg),
          // Unbounded: a seven-figure monthly total pushed this column past
          // the card edge and threw a RenderFlex overflow.
          Flexible(
            child: InkWell(
              key: const Key('expenseMonthlyTotal'),
              borderRadius: BorderRadius.circular(SBRadius.sm),
              onTap: () {
                final now = DateTime.now();
                final current = DateTime(now.year, now.month);
                setState(() {
                  _selectedMonth = _isSelectedMonth(current) ? null : current;
                });
              },
              child: Semantics(
                button: true,
                label: 'Filter expenses by this month',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _rupeeFormat.format(snapshot.monthlyTotal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                      textScaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.3),
                    ),
                    const SizedBox(height: SBSpacing.xxs),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('This Month', style: theme.textTheme.bodySmall),
                        Tooltip(
                          message: 'Filter this month',
                          child: Icon(
                            Icons.filter_alt_rounded,
                            size: SBSizes.iconSm,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SBSpacing.xxs),
                    Text(
                      '${_rupeeFormat.format(snapshot.monthlyTotal / DateTime.now().day)}/day',
                      key: const Key('expenseMonthlyAverage'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (delta != null)
                      Tooltip(
                        message: 'Filter by last month',
                        child: InkWell(
                          key: const Key('expenseMonthlyDeltaLink'),
                          borderRadius: BorderRadius.circular(SBRadius.xs),
                          onTap: () => setState(() {
                            _selectedMonth = _isSelectedMonth(lastMonth)
                                ? null
                                : lastMonth;
                          }),
                          child: Text(
                            '${delta >= 0 ? '+' : ''}'
                            '${delta.toStringAsFixed(0)}% vs last month',
                            key: const Key('expenseMonthlyDelta'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: delta <= 0
                                  ? success
                                  : theme.colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpendingTrend(
    ThemeData theme,
    ScreenshotBrainThemeExtension sb,
    ExpenseInsights insights,
  ) {
    final maxTotal = insights.peakMonthly;
    return SbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Average ${_rupeeFormat.format(insights.averageMonthly)} / month',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: sb.textSecondary,
                  ),
                ),
              ),
              Text(
                '${_rupeeCompactFormat.format(insights.trendTotal)} total',
                key: const Key('expenseTrendTotal'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: sb.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: SBSpacing.lg),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final bucket in insights.monthly)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SBSpacing.xxs,
                      ),
                      child: InkWell(
                        key: Key(
                          'expenseMonth_${bucket.month.year}_'
                          '${bucket.month.month}',
                        ),
                        borderRadius: BorderRadius.circular(SBRadius.sm),
                        onTap: () => setState(() {
                          _selectedMonth = _isSelectedMonth(bucket.month)
                              ? null
                              : bucket.month;
                        }),
                        child: Semantics(
                          button: true,
                          selected: _isSelectedMonth(bucket.month),
                          label:
                              'Filter by '
                              '${DateFormat('MMMM yyyy').format(bucket.month)}',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                bucket.total <= 0
                                    ? ''
                                    : _rupeeCompactFormat.format(bucket.total),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall,
                              ),
                              const SizedBox(height: SBSpacing.xs),
                              Container(
                                width: 22,
                                height: maxTotal <= 0
                                    ? 4
                                    : 6 + (76 * (bucket.total / maxTotal)),
                                decoration: BoxDecoration(
                                  color: _isSelectedMonth(bucket.month)
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.primary.withValues(
                                          alpha: bucket.total <= 0 ? 0.2 : 0.85,
                                        ),
                                  borderRadius: BorderRadius.circular(
                                    SBRadius.xs,
                                  ),
                                ),
                              ),
                              const SizedBox(height: SBSpacing.xs),
                              Text(
                                _monthAbbreviation.format(bucket.month),
                                maxLines: 1,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: _isSelectedMonth(bucket.month)
                                      ? theme.colorScheme.primary
                                      : sb.textTertiary,
                                  fontWeight: _isSelectedMonth(bucket.month)
                                      ? FontWeight.w600
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Fills the in-memory search with [query], moving the caret to the end so
  /// the keyboard keeps editing instead of inserting before the text.
  void _searchFor(String query) {
    _showAllRecent = false;
    _searchController.text = query;
    _searchController.selection = TextSelection.collapsed(offset: query.length);
    ref.read(expenseSearchQueryProvider.notifier).state = query;
  }

  Widget _buildTopMerchants(ThemeData theme, ExpenseInsights insights) {
    final merchants = [...insights.topMerchants]
      ..sort(
        (a, b) => _merchantsByCount
            ? b.count.compareTo(a.count)
            : b.total.compareTo(a.total),
      );
    return SbCard(
      child: Column(
        children: [
          for (var i = 0; i < merchants.length; i++) ...[
            if (i > 0) const Divider(height: SBSpacing.xl),
            InkWell(
              key: Key('expenseMerchant_${merchants[i].merchant}'),
              borderRadius: BorderRadius.circular(SBRadius.sm),
              onTap: () => _searchFor(merchants[i].merchant),
              child: Semantics(
                button: true,
                label:
                    'Search expenses for '
                    '${merchants[i].merchant}',
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.12,
                        ),
                        borderRadius: BorderRadius.circular(SBRadius.sm),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: SBSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            merchants[i].merchant,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${merchants[i].count} '
                            'payment${merchants[i].count == 1 ? '' : 's'}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: SBSpacing.sm),
                    Text(
                      _rupeeFormat.format(merchants[i].total),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWeekdayBreakdown(
    ThemeData theme,
    ScreenshotBrainThemeExtension sb,
    ExpenseSnapshot snapshot,
  ) {
    final totals = List<double>.filled(7, 0);
    for (final expense in snapshot.expenses) {
      // One NaN/Infinity amount poisoned its weekday total: the bar height
      // became NaN and Container's layout threw `Infinity or NaN toInt`,
      // taking down the whole dashboard. Negative rows cannot be spending
      // days either and used to produce negative bar heights.
      final amount = expense.amount;
      if (amount == null || !amount.isFinite || amount <= 0) continue;
      final date = expense.expenseDate ?? expense.createdAt;
      final index = date.weekday - 1;
      final next = totals[index] + amount;
      if (next.isFinite) totals[index] = next;
    }
    var max = 0.0;
    for (final total in totals) {
      if (total > max) max = total;
    }
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const dayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return SbCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: SBSpacing.xxs),
                child: Semantics(
                  label:
                      '${dayNames[i]}: '
                      '${_rupeeFormat.format(totals[i])}',
                  excludeSemantics: true,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        totals[i] <= 0
                            ? ''
                            : _rupeeCompactFormat.format(totals[i]),
                        maxLines: 1,
                        style: theme.textTheme.labelSmall,
                      ),
                      const SizedBox(height: SBSpacing.xs),
                      Container(
                        key: Key('weekdayBar_${i + 1}'),
                        width: 18,
                        height: max <= 0
                            ? 4
                            : (6 + (64 * (totals[i] / max))).clamp(4.0, 70.0),
                        decoration: BoxDecoration(
                          color: max > 0 && totals[i] == max
                              ? theme.colorScheme.primary
                              : theme.colorScheme.primary.withValues(
                                  alpha: totals[i] <= 0 ? 0.15 : 0.6,
                                ),
                          borderRadius: BorderRadius.circular(SBRadius.xs),
                        ),
                      ),
                      const SizedBox(height: SBSpacing.xs),
                      Text(
                        labels[i],
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: sb.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdown(
    ThemeData theme,
    ScreenshotBrainThemeExtension sb,
    ExpenseSnapshot snapshot,
  ) {
    // Refund-only and zero buckets are not spend categories: they used to
    // render negative percentages and empty bars, and could make the section
    // non-empty when there was nothing positive to show.
    final categories = <String, double>{
      for (final entry in snapshot.byCategory.entries)
        if (entry.value > 0 && entry.value.isFinite) entry.key: entry.value,
    };
    if (categories.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.category_outlined,
        title: 'No expenses recorded yet',
        subtitle: 'Detected expenses from your screenshots will appear here',
        iconSize: 32,
        actionLabel: 'Scan Now',
        onAction: () => ref.read(scanScreenshotsProvider.notifier).scan(),
      );
    }
    int countFor(String key) => snapshot.expenses
        .where((expense) => _categoryBucket(expense) == key.toLowerCase())
        .length;
    final sorted = categories.entries.toList()
      // Tie-break on the label: List.sort is not stable, so two categories
      // with equal spend swapped rows between rebuilds.
      ..sort((a, b) {
        if (_categoriesByCount) {
          final byCount = countFor(b.key).compareTo(countFor(a.key));
          if (byCount != 0) return byCount;
        }
        final byTotal = b.value.compareTo(a.value);
        return byTotal != 0 ? byTotal : a.key.compareTo(b.key);
      });
    return SbCard(
      child: Column(
        children: sorted.map((entry) {
          // Percentages come from the snapshot's own total — no re-fold.
          final percentage = snapshot.total > 0
              ? (entry.value / snapshot.total) * 100
              : 0.0;
          final catColor = expenseCategoryStyle(entry.key).color;
          final selected = _selectedCategory == entry.key;
          final count = countFor(entry.key);
          return Padding(
            padding: const EdgeInsets.only(bottom: SBSpacing.md),
            child: InkWell(
              key: Key('expenseCategory_${entry.key}'),
              borderRadius: BorderRadius.circular(SBRadius.sm),
              onTap: () => setState(() {
                _selectedCategory = selected ? null : entry.key;
              }),
              child: Semantics(
                button: true,
                selected: selected,
                label: 'Filter expenses by ${entry.key}',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // The label is the only elastic child; without Expanded a
                        // long category name pushed the amount off the right edge.
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: catColor,
                                  borderRadius: BorderRadius.circular(
                                    SBRadius.full,
                                  ),
                                ),
                              ),
                              const SizedBox(width: SBSpacing.sm),
                              Flexible(
                                child: Text(
                                  entry.key,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              const SizedBox(width: SBSpacing.xs),
                              Text(
                                '$count',
                                key: Key('expenseCategoryCount_${entry.key}'),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: sb.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: SBSpacing.sm),
                        if (selected)
                          Padding(
                            padding: const EdgeInsets.only(right: SBSpacing.xs),
                            child: Icon(
                              Icons.filter_alt_rounded,
                              size: SBSizes.iconSm,
                              color: catColor,
                            ),
                          ),
                        Text(
                          _rupeeFormat.format(entry.value),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SBSpacing.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(SBRadius.xs),
                      child: LinearProgressIndicator(
                        value: (percentage / 100).clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: sb.borderLight,
                        color: catColor,
                      ),
                    ),
                    const SizedBox(height: SBSpacing.xxs),
                    Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: sb.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _clearExpenseSearch() {
    _searchController.clear();
    ref.read(expenseSearchQueryProvider.notifier).state = '';
    FocusScope.of(context).unfocus();
  }

  Widget _buildSearchField(ScreenshotBrainThemeExtension sb) {
    final searchQuery = ref.watch(expenseSearchQueryProvider);
    return Container(
      decoration: BoxDecoration(
        color: sb.elevated,
        borderRadius: BorderRadius.circular(SBRadius.lg),
        border: Border.all(color: sb.borderLight),
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search merchant, category or amount...',
          border: InputBorder.none,
          filled: false,
          prefixIcon: Icon(
            Icons.search_rounded,
            color: sb.textTertiary,
            size: SBSizes.iconMd,
          ),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear search',
                  icon: Icon(
                    Icons.close_rounded,
                    color: sb.textTertiary,
                    size: SBSizes.iconMd,
                  ),
                  onPressed: _clearExpenseSearch,
                )
              : null,
        ),
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => FocusScope.of(context).unfocus(),
        onChanged: (value) =>
            ref.read(expenseSearchQueryProvider.notifier).state = value,
      ),
    );
  }

  Widget _buildSearchResults(ThemeData theme, ExpenseSnapshot snapshot) {
    // Filtering the in-memory snapshot: keystrokes never hit the database.
    final queryResults = snapshot.search(
      normalizeExpenseQuery(ref.watch(expenseSearchQueryProvider)),
    );
    // The category chip is still visible above the results, so it must also
    // narrow a search; leaving it ignored made the highlighted filter lie.
    final selected = _selectedCategory;
    final results = _sortExpenses(
      queryResults.where(_matchesFilters).toList(growable: false),
      _searchSort,
    );
    if (results.isEmpty) {
      if (selected != null && queryResults.isNotEmpty) {
        return EmptyStateWidget(
          icon: Icons.filter_alt_off_outlined,
          title: 'No $selected matches',
          subtitle:
              'Nothing in $selected matches this search. Clear the category '
              'filter to search every expense.',
          iconSize: 32,
          actionLabel: 'Clear filter',
          onAction: () => setState(() => _selectedCategory = null),
        );
      }
      return EmptyStateWidget(
        icon: Icons.search_off_rounded,
        title: 'No Expenses Found',
        subtitle: 'Try a different merchant, category or description',
        iconSize: 32,
        actionLabel: 'Clear Search',
        onAction: _clearExpenseSearch,
      );
    }
    // The count alone hid how much the matching set was worth; a search for
    // "uber" should answer "how much did I spend on Uber", not just "how many
    // rows". Non-finite amounts are skipped, matching the CSV total contract.
    final matchingTotal = results.fold<double>(0, (sum, expense) {
      final amount = expense.amount;
      return amount != null && amount.isFinite ? sum + amount : sum;
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: SbSectionHeader(title: 'Search Results')),
            Text(
              '${results.length} found · ${_rupeeFormat.format(matchingTotal)}',
              key: const Key('expenseSearchResultCount'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            PopupMenuButton<_RecentSort>(
              key: const Key('expenseSearchSort'),
              tooltip: 'Sort: ${_searchSort.label}',
              icon: const Icon(Icons.sort_rounded, size: SBSizes.iconMd),
              onSelected: (sort) {
                if (sort != _searchSort) {
                  setState(() => _searchSort = sort);
                }
              },
              itemBuilder: (context) => [
                for (final sort in _RecentSort.values)
                  CheckedPopupMenuItem<_RecentSort>(
                    value: sort,
                    checked: sort == _searchSort,
                    child: Text(sort.label),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: SBSpacing.md),
        ...results.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: SBSpacing.sm),
            child: _ExpenseCard(
              key: ValueKey('expenseCard_${e.id}'),
              expense: e,
            ),
          ),
        ),
      ],
    );
  }

  /// Sorts [items] in place and returns them, so the recent list and search
  /// results share one definition of newest/oldest/highest.
  List<ExpenseItem> _sortExpenses(List<ExpenseItem> items, _RecentSort sort) {
    switch (sort) {
      case _RecentSort.newest:
        items.sort((a, b) {
          final byDate = (b.expenseDate ?? b.createdAt).compareTo(
            a.expenseDate ?? a.createdAt,
          );
          return byDate != 0 ? byDate : b.id.compareTo(a.id);
        });
      case _RecentSort.oldest:
        items.sort((a, b) {
          final byDate = (a.expenseDate ?? a.createdAt).compareTo(
            b.expenseDate ?? b.createdAt,
          );
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });
      case _RecentSort.highest:
        items.sort((a, b) {
          final byAmount = (b.amount ?? 0).compareTo(a.amount ?? 0);
          if (byAmount != 0) return byAmount;
          return (b.expenseDate ?? b.createdAt).compareTo(
            a.expenseDate ?? a.createdAt,
          );
        });
    }
    return items;
  }

  Widget _buildRecentExpenses(ExpenseSnapshot snapshot) {
    final recent = _sortExpenses(
      snapshot.expenses.where(_matchesFilters).toList(growable: false),
      _recentSort,
    );
    final limit = _showAllRecent ? recent.length : ExpenseSnapshot.recentLimit;
    final limited = recent.take(limit).toList();
    final hasMore = recent.length > limited.length;
    if (limited.isEmpty) {
      if (_hasFilters && snapshot.expenses.isNotEmpty) {
        return EmptyStateWidget(
          icon: Icons.filter_alt_off_outlined,
          title: 'No matching expenses',
          subtitle:
              'Nothing matches the active category and month filters. Clear '
              'them to see every expense.',
          iconSize: 32,
          actionLabel: 'Clear filters',
          onAction: _clearExpenseFilters,
        );
      }
      return EmptyStateWidget(
        icon: Icons.receipt_long_rounded,
        title: 'No Expenses Yet',
        subtitle: 'Scan screenshots to detect expenses automatically',
        iconSize: 32,
        actionLabel: 'Scan Now',
        onAction: () => ref.read(scanScreenshotsProvider.notifier).scan(),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_hasFilters)
          Padding(
            padding: const EdgeInsets.only(bottom: SBSpacing.sm),
            child: Wrap(
              spacing: SBSpacing.sm,
              runSpacing: SBSpacing.xs,
              children: [
                if (_selectedCategory != null)
                  InputChip(
                    key: const Key('expenseCategoryFilterChip'),
                    label: Text(_selectedCategory!),
                    deleteIcon: const Tooltip(
                      message: 'Remove category filter',
                      child: Icon(
                        Icons.close_rounded,
                        key: Key('removeExpenseCategoryFilter'),
                        size: SBSizes.iconSm,
                      ),
                    ),
                    onDeleted: () => setState(() {
                      _selectedCategory = null;
                      _showAllRecent = false;
                    }),
                  ),
                if (_selectedMonth != null)
                  InputChip(
                    key: const Key('expenseMonthFilterChip'),
                    label: Text(DateFormat('MMM yyyy').format(_selectedMonth!)),
                    deleteIcon: const Tooltip(
                      message: 'Remove month filter',
                      child: Icon(
                        Icons.close_rounded,
                        key: Key('removeExpenseMonthFilter'),
                        size: SBSizes.iconSm,
                      ),
                    ),
                    onDeleted: () => setState(() {
                      _selectedMonth = null;
                      _showAllRecent = false;
                    }),
                  ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: SbSectionHeader(
                title: _hasFilters
                    ? _filterLabel
                    : 'Recent Expenses · ${snapshot.count} total',
              ),
            ),
            if (_hasFilters)
              Tooltip(
                message: 'Clear all filters',
                child: TextButton(
                  key: const Key('clearExpenseFilters'),
                  onPressed: _clearExpenseFilters,
                  child: const Text('Clear'),
                ),
              ),
            PopupMenuButton<_RecentSort>(
              key: const Key('expenseRecentSort'),
              tooltip: 'Sort: ${_recentSort.label}',
              icon: const Icon(Icons.sort_rounded, size: SBSizes.iconMd),
              onSelected: (sort) {
                if (sort != _recentSort) {
                  setState(() => _recentSort = sort);
                }
              },
              itemBuilder: (context) => [
                for (final sort in _RecentSort.values)
                  CheckedPopupMenuItem<_RecentSort>(
                    value: sort,
                    checked: sort == _recentSort,
                    child: Text(sort.label),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: SBSpacing.md),
        ...limited.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: SBSpacing.sm),
            child: _ExpenseCard(
              key: ValueKey('expenseCard_${e.id}'),
              expense: e,
            ),
          ),
        ),
        if (hasMore)
          Align(
            alignment: Alignment.center,
            child: Tooltip(
              message: 'Show every matching expense',
              child: TextButton(
                key: const Key('showAllRecentExpenses'),
                onPressed: () => setState(() => _showAllRecent = true),
                child: Text('Show all (${recent.length})'),
              ),
            ),
          ),
      ],
    );
  }

  /// Lower-cased category bucket, folding blank labels into 'Other' exactly
  /// like the breakdown rows.
  String _categoryBucket(ExpenseItem expense) {
    final stored = (expense.category ?? '').trim();
    return (stored.isEmpty ? 'Other' : stored).toLowerCase();
  }
}

class _ExpenseCard extends ConsumerWidget {
  final ExpenseItem expense;

  const _ExpenseCard({super.key, required this.expense});

  /// Confirms before removing an OCR-detected row. The screenshot itself is
  /// kept, so the only thing lost is the parsed amount/merchant — which is
  /// exactly the data a bad extraction gets wrong.
  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Expense?'),
        content: Text(
          'Remove "${expense.merchantDisplay}" '
          '(${expense.amountDisplay}) from your expenses? '
          'The screenshot itself is kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirmDeleteExpense'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Delete',
              style: TextStyle(
                color: Theme.of(dialogContext).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _delete(context, ref);
  }

  /// Moves the row to [category] through the mutation provider, refreshing
  /// the list/home caches on success and keeping the row tappable on failure.
  Future<void> _updateCategory(
    BuildContext context,
    WidgetRef ref,
    String category,
  ) async {
    if (category == expense.categoryDisplay) return;
    final args = (id: expense.id, category: category);
    try {
      await ref.read(updateExpenseCategoryProvider(args).future);
      if (!context.mounted) return;
      context.showSnack('Moved to $category.');
    } catch (error, stack) {
      ref.invalidate(updateExpenseCategoryProvider(args));
      debugPrint('[Expenses] Recategorize failed: $error\n$stack');
      if (!context.mounted) return;
      context.showErrorSnack(
        'Could not change the category.',
        onRetry: () => _updateCategory(context, ref, category),
      );
    }
  }

  /// Shows the fields the card cannot fit (description, full date) and a
  /// route back to the screenshot the row was extracted from.
  Future<void> _showDetails(BuildContext context) async {
    final theme = Theme.of(context);
    await SbBottomSheet.show<void>(
      context: context,
      title: 'Expense',
      child: Padding(
        padding: const EdgeInsets.all(SBSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense.merchantDisplay,
                        style: theme.textTheme.titleLarge,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.3),
                      ),
                      const SizedBox(height: SBSpacing.xxs),
                      Text(
                        '${expense.categoryDisplay} · '
                        '${expense.dateDisplay}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SBSpacing.md),
                Text(
                  expense.amountDisplay,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.successFor(theme.brightness),
                  ),
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.3),
                ),
              ],
            ),
            if ((expense.description ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: SBSpacing.lg),
              Text(
                'Description',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: SBSpacing.xs),
              Text(
                expense.description!.trim(),
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: SBSpacing.lg),
            SbBottomSheetAction(
              key: const Key('viewExpenseScreenshot'),
              icon: Icons.image_rounded,
              label: 'View source screenshot',
              onTap: () => context.push(
                AppRoutes.screenshotDetail(expense.screenshotId.toString()),
              ),
            ),
            const SizedBox(height: SBSpacing.sm),
            SbBottomSheetAction(
              key: const Key('copyExpenseDetails'),
              icon: Icons.copy_all_rounded,
              label: 'Copy details',
              onTap: () => _copyDetails(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyDetails(BuildContext context) async {
    final description = (expense.description ?? '').trim();
    final text = [
      expense.merchantDisplay,
      '${expense.categoryDisplay} · ${expense.dateDisplay}',
      expense.amountDisplay,
      if (description.isNotEmpty) description,
    ].join('\n');
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      context.showSnack('Expense details copied.');
    } catch (error, stack) {
      debugPrint('[Expenses] Copy details failed: $error\n$stack');
      if (!context.mounted) return;
      context.showErrorSnack('Could not copy the details.');
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(deleteExpenseProvider(expense.id).future);
      if (!context.mounted) return;
      context.showSnack('Expense deleted.');
    } catch (error, stack) {
      // Drop the failed attempt so a second tap retries instead of replaying
      // the cached AsyncError.
      ref.invalidate(deleteExpenseProvider(expense.id));
      debugPrint('[Expenses] Delete failed: $error\n$stack');
      if (!context.mounted) return;
      context.showErrorSnack(
        'Could not delete this expense.',
        onRetry: () => _delete(context, ref),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return SbCard(
      padding: const EdgeInsets.symmetric(
        horizontal: SBSpacing.lg,
        vertical: SBSpacing.md,
      ),
      onTap: () => _showDetails(context),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(SBSpacing.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(SBRadius.sm),
            ),
            child: Icon(
              Icons.receipt_rounded,
              color: theme.colorScheme.primary,
              size: SBSizes.iconMd,
            ),
          ),
          const SizedBox(width: SBSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.merchantDisplay,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: SBSpacing.xxs),
                Row(
                  children: [
                    Flexible(
                      child: PopupMenuButton<String>(
                        key: Key('expenseCategoryMenu_${expense.id}'),
                        tooltip: 'Change category',
                        padding: EdgeInsets.zero,
                        onSelected: (category) =>
                            _updateCategory(context, ref, category),
                        itemBuilder: (context) {
                          final current = expense.categoryDisplay;
                          // Keep a legacy/custom label selectable even when it
                          // is not part of the canonical taxonomy.
                          final labels = expenseCategoryLabels;
                          final options = [
                            if (!labels.contains(current)) current,
                            ...labels,
                          ];
                          return [
                            for (final category in options)
                              PopupMenuItem<String>(
                                key: Key(
                                  'expenseCategoryOption_${expense.id}_$category',
                                ),
                                value: category,
                                child: Row(
                                  children: [
                                    if (category == current)
                                      Icon(
                                        Icons.check_rounded,
                                        size: SBSizes.iconSm,
                                        color: theme.colorScheme.primary,
                                      )
                                    else
                                      const SizedBox(width: SBSizes.iconSm),
                                    const SizedBox(width: SBSpacing.xs),
                                    Text(category),
                                  ],
                                ),
                              ),
                          ];
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                expense.categoryDisplay,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down_rounded,
                              size: SBSizes.iconSm,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      ' \u2022 ${expense.dateDisplay}',
                      maxLines: 1,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: SBSpacing.md),
          Text(
            expense.amountDisplay,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.successFor(theme.brightness),
            ),
          ),
          IconButton(
            key: Key('deleteExpense_${expense.id}'),
            tooltip: 'Delete expense',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: SBSizes.iconMd,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
    );
  }
}

/// Ordering options for the recent-expenses list.
enum _RecentSort {
  newest('Newest first'),
  oldest('Oldest first'),
  highest('Highest amount');

  const _RecentSort(this.label);

  final String label;
}
