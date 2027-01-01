import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/num_extensions.dart';
import '../providers/home_provider.dart';
import '../../screenshots/providers/screenshot_provider.dart';
import '../../expenses/models/expense_item.dart';
import '../../../core/design/tokens.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/router/app_router.dart';
import '../../../core/components/sb_card.dart';
import '../../../core/components/sb_stat_card.dart';
import '../../../core/components/sb_section_header.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';

/// The home route: a dashboard over [homeStatsProvider] with stat tiles,
/// quick actions (scan, search, browse, expenses), a recent-expenses list
/// and the first-run empty state.
///
/// Loading, error (with retry) and empty states are handled inline; the
/// dashboard supports pull-to-refresh and shows a scanning banner while a
/// scan pass is running.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(homeStatsProvider);
    final isScanning = ref.watch(scanningProvider);

    return Scaffold(
      body: statsAsync.when(
        loading: () => const LoadingWidget(
          message: 'Loading your dashboard...',
          icon: Icons.dashboard_rounded,
        ),
        error: (error, stack) {
          // Technical detail stays in the logs (repo-wide debugPrint pattern);
          // the user sees a short, actionable sentence instead of a dump.
          debugPrint(
            '[HomeDashboard] Could not load dashboard: $error\n$stack',
          );
          return AppErrorWidget(
            title: 'Could not load dashboard',
            message: "We couldn't load your dashboard. Please try again.",
            icon: Icons.dashboard_outlined,
            onRetry: () => ref.invalidate(homeStatsProvider),
          );
        },
        data: (stats) {
          if (stats.screenshotCount == 0 && !isScanning) {
            return _EmptyHome(
              scan: () => ref.read(scanScreenshotsProvider.notifier).scan(),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(homeStatsProvider);
              // Await only to keep the material spinner up until the reload
              // settles; a failure must NOT escape this callback —
              // RefreshIndicator would leave its spinner hanging on an
              // unhandled error. The reload's AsyncError state is what
              // renders the failure, via the when() above.
              try {
                await ref.read(homeStatsProvider.future);
              } catch (error, stack) {
                // Swallowed on purpose (see above), but never silently:
                // without this a refresh that keeps failing leaves no trace.
                debugPrint('[HomeDashboard] Refresh failed: $error\n$stack');
              }
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                _SliverAppBar(isScanning: isScanning),
                if (isScanning)
                  const SliverToBoxAdapter(child: _ScanningBanner()),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    SBSpacing.lg,
                    SBSpacing.lg,
                    SBSpacing.lg,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(child: _StatsGrid(stats: stats)),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    SBSpacing.lg,
                    SBSpacing.md,
                    SBSpacing.lg,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _ProcessingProgress(stats: stats),
                  ),
                ),
                if (stats.hasCategoryBreakdown) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      SBSpacing.lg,
                      SBSpacing.xxl,
                      SBSpacing.lg,
                      SBSpacing.md,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: SbSectionHeader(
                        title: 'Top Categories',
                        actionLabel: 'View All',
                        onAction: () => context.push(AppRoutes.categories),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SBSpacing.lg,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _CategoryBreakdown(
                        byCategory: stats.expensesByCategory,
                        counts: stats.expenseCountsByCategory,
                        total: stats.totalExpenses,
                      ),
                    ),
                  ),
                ],
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    SBSpacing.lg,
                    SBSpacing.xxl,
                    SBSpacing.lg,
                    SBSpacing.md,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SbSectionHeader(title: 'Quick Actions'),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: SBSpacing.lg),
                  sliver: SliverToBoxAdapter(
                    child: _QuickActions(
                      isScanning: isScanning,
                      onScan: () =>
                          ref.read(scanScreenshotsProvider.notifier).scan(),
                    ),
                  ),
                ),
                if (stats.hasRecentExpenses) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      SBSpacing.lg,
                      SBSpacing.xxl,
                      SBSpacing.lg,
                      SBSpacing.md,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: SbSectionHeader(
                        title: 'Recent Expenses',
                        actionLabel: 'View All',
                        onAction: () => context.push(AppRoutes.expenses),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SBSpacing.lg,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _RecentExpensesList(
                        expenses: stats.recentExpenses,
                      ),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(
                  child: SizedBox(height: SBSpacing.xxxl),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SliverAppBar extends ConsumerWidget {
  final bool isScanning;

  const _SliverAppBar({required this.isScanning});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return SliverAppBar(
      floating: true,
      snap: true,
      // The title slot is bounded by the two action buttons; wrapping text
      // there overflows the fixed app-bar height at large font scales.
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Screenshot Brain',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall,
            // Same clamp family as SbSectionHeader: a 2x scale factor made
            // the AppBar title block grow past the action buttons' row.
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.3),
          ),
          Text(
            'Your intelligent screenshot assistant',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.2),
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: SBSpacing.sm),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(SBRadius.lg),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: IconButton(
            icon: const Icon(Icons.search_rounded, size: SBSizes.iconMd),
            onPressed: () => context.push(AppRoutes.search),
            tooltip: 'Search',
          ),
        ),
        Container(
          margin: const EdgeInsets.only(right: SBSpacing.sm),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(SBRadius.lg),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: IconButton(
            icon: const Icon(Icons.settings_rounded, size: SBSizes.iconMd),
            onPressed: () => context.push(AppRoutes.settings),
            tooltip: 'Settings',
          ),
        ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final HomeStats stats;

  const _StatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final success = AppColors.successFor(theme.brightness);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: SbStatCard(
                key: const Key('homeScreenshotsStat'),
                icon: Icons.photo_library_rounded,
                label: 'Screenshots',
                value: '${stats.screenshotCount}',
                onTap: () => context.push(AppRoutes.screenshots),
              ),
            ),
            const SizedBox(width: SBSpacing.md),
            Expanded(
              child: SbStatCard(
                icon: Icons.receipt_long_rounded,
                label: 'Expenses',
                value: '${stats.expenseCount}',
                onTap: () => context.push(AppRoutes.expenses),
              ),
            ),
          ],
        ),
        const SizedBox(height: SBSpacing.md),
        Row(
          children: [
            Expanded(
              child: Tooltip(
                message: 'Open pending screenshots',
                child: SbStatCard(
                  key: const Key('homeUnprocessedStat'),
                  icon: Icons.hourglass_empty_rounded,
                  label: 'Unprocessed',
                  value: '${stats.unprocessedCount}',
                  onTap: () =>
                      context.push('${AppRoutes.screenshots}?status=pending'),
                ),
              ),
            ),
            const SizedBox(width: SBSpacing.md),
            Expanded(
              child: SbStatCard(
                key: const Key('homeMonthlyStat'),
                icon: Icons.calendar_month_rounded,
                label: 'This Month',
                value: stats.monthlyExpenses.toIndianRupees(),
                color: theme.colorScheme.primary,
                onTap: () {
                  final now = DateTime.now();
                  final month =
                      '${now.year}-${now.month.toString().padLeft(2, '0')}';
                  context.push('${AppRoutes.expenses}?month=$month');
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: SBSpacing.md),
        SbStatCard(
          icon: Icons.account_balance_wallet_rounded,
          label: 'Total Spent',
          value: stats.totalExpenses.toIndianRupees(),
          color: success,
        ),
      ],
    );
  }
}

/// Spend per category straight from the shared expense snapshot — no
/// ad-hoc recomputation or extra database scans on the screen side.
class _CategoryBreakdown extends StatelessWidget {
  final Map<String, double> byCategory;
  final Map<String, int> counts;
  final double total;

  const _CategoryBreakdown({
    required this.byCategory,
    required this.counts,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Canonical order (total desc, name asc): the tie-break keeps the top-3
    // deterministic for equally-spending categories instead of inheriting
    // the map's iteration order — Dart's List.sort is not stable for larger
    // lists. Mirrors the expense snapshot's documented contract.
    final sorted = byCategory.entries.toList()
      ..sort((a, b) {
        final byTotal = b.value.compareTo(a.value);
        return byTotal != 0 ? byTotal : a.key.compareTo(b.key);
      });
    final top = sorted.take(3).toList();
    final hidden = sorted.length - top.length;

    return SbCard(
      child: Column(
        children: [
          ...top.map((entry) {
            final percentage = total > 0 ? (entry.value / total) * 100 : 0.0;
            return InkWell(
              key: Key('homeCategory_${entry.key}'),
              borderRadius: BorderRadius.circular(SBRadius.sm),
              onTap: () => context.push(
                '${AppRoutes.expenses}?category='
                '${Uri.encodeComponent(entry.key)}',
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: SBSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Long/uncategorised labels must not wrap into a
                          // second line and outgrow the amount column.
                          Text(
                            entry.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(
                            '${counts[entry.key] ?? 0} '
                            '${(counts[entry.key] ?? 0) == 1 ? 'expense' : 'expenses'}',
                            key: Key('homeCategoryCount_${entry.key}'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      entry.value.toIndianRupees(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: SBSpacing.sm),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '${percentage.toStringAsFixed(0)}%',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (hidden > 0)
            Padding(
              padding: const EdgeInsets.only(top: SBSpacing.xs),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '+$hidden more ${hidden == 1 ? 'category' : 'categories'}',
                  key: const Key('homeHiddenCategories'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Thin progress line showing how much of the library has been processed.
///
/// The dashboard previously only showed a raw "Unprocessed" count; a bar
/// makes the remaining work legible at a glance and disappears once the
/// library is fully processed.
class _ProcessingProgress extends StatelessWidget {
  final HomeStats stats;

  const _ProcessingProgress({required this.stats});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (stats.screenshotCount == 0) return const SizedBox.shrink();
    final ratio = stats.processedRatio;
    final done = stats.isFullyProcessed;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                done
                    ? 'All screenshots processed'
                    : '${stats.processedCount} of ${stats.screenshotCount} processed',
                key: const Key('homeProcessingLabel'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              '${(ratio * 100).round()}%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: done
                    ? AppColors.successFor(theme.brightness)
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (!done)
              Icon(
                Icons.chevron_right_rounded,
                size: SBSizes.iconSm,
                color: theme.colorScheme.onSurfaceVariant,
              ),
          ],
        ),
        const SizedBox(height: SBSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(SBRadius.full),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            color: done
                ? AppColors.successFor(theme.brightness)
                : theme.colorScheme.primary,
          ),
        ),
      ],
    );
    if (done) return content;
    // The bar doubles as the "finish the backlog" call to action; the
    // Unprocessed stat already links to the same filtered library.
    return Semantics(
      button: true,
      label: 'Review pending screenshots',
      child: InkWell(
        key: const Key('homeProcessingProgress'),
        borderRadius: BorderRadius.circular(SBRadius.sm),
        onTap: () => context.push('${AppRoutes.screenshots}?status=pending'),
        child: content,
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final bool isScanning;
  final VoidCallback onScan;

  const _QuickActions({required this.isScanning, required this.onScan});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ActionButton(
          icon: Icons.document_scanner_rounded,
          label: 'Scan',
          isLoading: isScanning,
          onTap: isScanning ? null : onScan,
        ),
        const SizedBox(width: SBSpacing.md),
        _ActionButton(
          icon: Icons.category_rounded,
          label: 'Categories',
          onTap: () => context.push(AppRoutes.categories),
        ),
        const SizedBox(width: SBSpacing.md),
        _ActionButton(
          icon: Icons.receipt_rounded,
          label: 'Expenses',
          onTap: () => context.push(AppRoutes.expenses),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isLoading;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: SbCard(
        padding: const EdgeInsets.symmetric(vertical: SBSpacing.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(SBRadius.xl),
          onTap: onTap,
          child: Column(
            children: [
              if (isLoading)
                SizedBox(
                  width: SBSizes.iconXxl,
                  height: SBSizes.iconXxl,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: theme.colorScheme.primary,
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(SBSpacing.sm),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(SBRadius.sm),
                  ),
                  child: Icon(
                    icon,
                    color: theme.colorScheme.primary,
                    size: SBSizes.iconXl,
                  ),
                ),
              const SizedBox(height: SBSpacing.sm),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentExpensesList extends StatelessWidget {
  final List<ExpenseItem> expenses;

  const _RecentExpensesList({required this.expenses});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: expenses.take(5).map((expense) {
        return Padding(
          padding: const EdgeInsets.only(bottom: SBSpacing.sm),
          child: SbCard(
            key: Key('homeRecentExpense_${expense.id}'),
            padding: const EdgeInsets.symmetric(
              horizontal: SBSpacing.lg,
              vertical: SBSpacing.md,
            ),
            onTap: () => context.push(
              '${AppRoutes.expenses}?search='
              '${Uri.encodeComponent(expense.merchantDisplay)}',
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(SBSpacing.sm),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(SBRadius.sm),
                  ),
                  child: Icon(
                    Icons.receipt_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: SBSizes.iconMd,
                  ),
                ),
                const SizedBox(width: SBSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Merchant names are OCR text (e.g. unbreakable UPI
                      // vpis); single-line ellipsis keeps the fixed-width
                      // amount anchored right instead of overflowing the
                      // row or inflating the tile height.
                      Text(
                        // The extractor can store an empty merchant/category
                        // string; the display getters fold those into
                        // "Unknown"/"Other" instead of rendering a blank row.
                        expense.merchantDisplay,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: SBSpacing.xxs),
                      Text(
                        '${expense.categoryDisplay} \u2022 ${expense.dateDisplay}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  expense.amountDisplay,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.successFor(Theme.of(context).brightness),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _EmptyHome extends StatelessWidget {
  final VoidCallback scan;

  const _EmptyHome({required this.scan});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: EmptyStateWidget(
        icon: Icons.photo_library_outlined,
        title: 'No screenshots yet',
        subtitle:
            'Scan your device to automatically organize screenshots, detect expenses, and find important documents.',
        action: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('homeScanAction'),
            onPressed: scan,
            icon: const Icon(
              Icons.document_scanner_rounded,
              size: SBSizes.iconMd,
            ),
            label: const Text('Scan Screenshots'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: SBSpacing.lg),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanningBanner extends StatelessWidget {
  const _ScanningBanner();

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SBSpacing.lg,
        SBSpacing.sm,
        SBSpacing.lg,
        0,
      ),
      child: Semantics(
        liveRegion: true,
        label: 'Scanning for screenshots',
        child: SbCard(
          padding: const EdgeInsets.all(SBSpacing.lg),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: primary,
                ),
              ),
              const SizedBox(width: SBSpacing.md),
              // Row children must be bounded: an unbounded Text here overflowed
              // the fixed-width card once the banner label + spinner exceeded
              // the row (large font scales on small phones).
              Expanded(
                child: Text(
                  'Scanning for screenshots...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
