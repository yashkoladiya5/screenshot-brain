import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../expenses/models/expense_item.dart';
import '../../expenses/providers/expense_mutations.dart';
import '../../expenses/providers/expense_provider.dart';
import '../models/screenshot_item.dart';
import '../providers/screenshot_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/design/tokens.dart';
import '../../../core/components/sb_bottom_sheet.dart';
import '../../../core/components/sb_bottom_sheet_action.dart';
import '../../../core/components/sb_card.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/utils/date_extensions.dart';
import '../../../core/utils/file_extensions.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/sb_file_image.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';

/// Single-screenshot detail with OCR text, formatted metadata and
/// share/delete actions wired through the screenshot providers.
class ScreenshotDetailScreen extends ConsumerStatefulWidget {
  final String screenshotId;
  const ScreenshotDetailScreen({super.key, required this.screenshotId});

  @override
  ConsumerState<ScreenshotDetailScreen> createState() =>
      _ScreenshotDetailScreenState();
}

class _ScreenshotDetailScreenState
    extends ConsumerState<ScreenshotDetailScreen> {
  bool _textExpanded = false;

  /// Prevents a double tap on Delete from stacking two confirmation dialogs;
  /// confirming the second then popped an already-popped route and surfaced a
  /// bogus failure snackbar. Mirrors the viewer's guard.
  bool _deleteRequested = false;

  /// True while a platform share call is in flight, so double tapping either
  /// share action cannot open the sheet twice.
  bool _shareRequested = false;
  bool _shareTextRequested = false;

  int get _id => int.tryParse(widget.screenshotId) ?? 0;

  Future<void> _share(ScreenshotItem screenshot) async {
    if (_shareRequested) return;
    _shareRequested = true;
    try {
      await Share.shareXFiles([
        XFile(screenshot.filePath),
      ], text: screenshot.extractedText ?? '');
    } catch (error, stack) {
      // The file can leave the gallery between the scan and the tap, and the
      // platform sheet fails on its own; both used to escape as an unhandled
      // async error with the user seeing nothing happen.
      debugPrint('[ScreenshotDetail] Share failed: $error\n$stack');
      if (!mounted) return;
      context.showErrorSnack(
        'Could not share this screenshot.',
        onRetry: () => _share(screenshot),
      );
    } finally {
      _shareRequested = false;
    }
  }

  Future<void> _editCategory(ScreenshotItem screenshot) async {
    final current = screenshot.categoryDisplay;
    final labels = screenshotCategoryLabels;
    // Keep a legacy/custom label selectable even when it is not canonical.
    final options = [if (!labels.contains(current)) current, ...labels];
    await SbBottomSheet.show<void>(
      context: context,
      title: 'Change category',
      // The taxonomy has a dozen buckets; a min-size Column overflowed the
      // sheet on short screens, so the picker gets a bounded, scrollable body.
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.55,
        child: ListView(
          padding: const EdgeInsets.all(SBSpacing.lg),
          children: [
            for (final category in options)
              Padding(
                padding: const EdgeInsets.only(bottom: SBSpacing.sm),
                child: SbBottomSheetAction(
                  key: Key('screenshotCategory_$category'),
                  icon: screenshotCategoryStyle(category).icon,
                  label: category == current ? '✓ $category' : category,
                  onTap: () => _setCategory(screenshot, category),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _setCategory(ScreenshotItem screenshot, String category) async {
    if (category == screenshot.categoryDisplay) return;
    final args = (id: screenshot.id, category: category);
    try {
      await ref.read(updateScreenshotCategoryProvider(args).future);
      if (!mounted) return;
      context.showSnack('Moved to $category.');
    } catch (error, stack) {
      ref.invalidate(updateScreenshotCategoryProvider(args));
      debugPrint('[ScreenshotDetail] Category update failed: $error\n$stack');
      if (!mounted) return;
      context.showErrorSnack(
        'Could not change the category.',
        onRetry: () => _setCategory(screenshot, category),
      );
    }
  }

  Future<void> _copyPath(
    BuildContext context,
    ScreenshotItem screenshot,
  ) async {
    try {
      await Clipboard.setData(ClipboardData(text: screenshot.filePath));
      if (!context.mounted) return;
      context.showSnack('File path copied.');
    } catch (error, stack) {
      debugPrint('[ScreenshotDetail] Copy path failed: $error\n$stack');
      if (!context.mounted) return;
      context.showErrorSnack('Could not copy the file path.');
    }
  }

  Future<void> _shareText(ScreenshotItem screenshot) async {
    final text = screenshot.trimmedText;
    if (text == null) return;
    if (_shareTextRequested) return;
    _shareTextRequested = true;
    try {
      await Share.share(text, subject: 'Extracted text');
    } catch (error, stack) {
      debugPrint('[ScreenshotDetail] Share text failed: $error\n$stack');
      if (!mounted) return;
      context.showErrorSnack(
        'Could not share the text.',
        onRetry: () => _shareText(screenshot),
      );
    } finally {
      _shareTextRequested = false;
    }
  }

  Future<void> _copyText(ScreenshotItem screenshot) async {
    final text = screenshot.trimmedText;
    if (text == null) {
      context.showSnack('No extracted text to copy.');
      return;
    }
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      context.showSnack('Extracted text copied.');
    } catch (error, stack) {
      debugPrint('[ScreenshotDetail] Copy failed: $error\n$stack');
      if (!mounted) return;
      context.showErrorSnack('Could not copy the text.');
    }
  }

  Future<void> _delete() async {
    if (_deleteRequested) return;
    _deleteRequested = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Screenshot'),
        content: const Text('Are you sure you want to delete this screenshot?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirmDelete'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      _deleteRequested = false;
      return;
    }
    try {
      // Awaited (the old fire-and-forget `ref.read(...)` swallowed errors):
      // the provider deletes the row + linked expense and invalidates the
      // list/home providers itself.
      await ref.read(deleteScreenshotProvider(_id).future);
      _deleteRequested = false;
      if (!mounted) return;
      AppRouter.popOrGoHome(context);
    } catch (error, stack) {
      _deleteRequested = false;
      // Drop the failed attempt so a second tap really retries instead of
      // replaying the cached AsyncError.
      ref.invalidate(deleteScreenshotProvider(_id));
      // Log the technical detail (repo-wide debugPrint pattern); show the user
      // a short, actionable message instead of an exception dump.
      debugPrint('[ScreenshotDetail] Delete failed: $error\n$stack');
      if (!mounted) return;
      context.showErrorSnack(
        'Could not delete this screenshot.',
        onRetry: _delete,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenshotAsync = ref.watch(screenshotDetailProvider(_id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Details'),
        actions: [
          IconButton(
            key: const Key('copyTextButton'),
            icon: const Icon(Icons.copy_all_rounded),
            tooltip: 'Copy text',
            // Disabled (rather than silently no-op) when the row has no OCR
            // text: the tap used to show a snackbar explaining nothing.
            onPressed: () {
              final screenshot = ref
                  .read(screenshotDetailProvider(_id))
                  .valueOrNull;
              if (screenshot == null || !screenshot.hasExtractedText) return;
              _copyText(screenshot);
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Share',
            onPressed: () {
              // Reading the AsyncValue instead of `.future` means a failed
              // detail query cannot throw out of this callback (nothing here
              // is awaited, so no use of a disposed context either); the
              // error branch already renders the retry.
              final screenshot = ref
                  .read(screenshotDetailProvider(_id))
                  .valueOrNull;
              if (screenshot == null) return;
              _share(screenshot);
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'Delete',
            onPressed: _delete,
          ),
        ],
      ),
      body: screenshotAsync.when(
        loading: () => const LoadingWidget(message: 'Loading details...'),
        error: (error, stack) {
          // Technical detail stays in the logs (repo-wide debugPrint pattern);
          // the user sees a short, actionable sentence instead of a dump.
          debugPrint(
            '[ScreenshotDetail] Could not load details: $error\n$stack',
          );
          return AppErrorWidget(
            title: 'Could not load details',
            message: "We couldn't load these details. Please try again.",
            onRetry: () => ref.invalidate(screenshotDetailProvider(_id)),
          );
        },
        data: (screenshot) {
          if (screenshot == null) {
            return EmptyStateWidget(
              icon: Icons.image_not_supported_outlined,
              title: 'Screenshot not found',
              subtitle: 'It may have been deleted from the library.',
              actionLabel: 'Go back',
              onAction: () => AppRouter.popOrGoHome(context),
            );
          }
          return _DetailBody(
            screenshot: screenshot,
            textExpanded: _textExpanded,
            onToggleText: () => setState(() => _textExpanded = !_textExpanded),
            onOpenViewer: () =>
                context.push(AppRoutes.viewer(widget.screenshotId)),
            onShare: () => _share(screenshot),
            onShareText: () => _shareText(screenshot),
            onEditCategory: () => _editCategory(screenshot),
            onCopyPath: () => _copyPath(context, screenshot),
          );
        },
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  /// Longest edge (physical px) the preview is decoded at. The slot is
  /// ~400x300dp, so a native 1440x3040 capture costs ~4x the pixels it can
  /// ever show; the fullscreen viewer still decodes at full resolution.
  static const int _previewDecodeWidth = 1080;

  final ScreenshotItem screenshot;
  final bool textExpanded;
  final VoidCallback onToggleText;
  final VoidCallback onOpenViewer;
  final Future<void> Function() onShare;
  final Future<void> Function() onShareText;
  final VoidCallback onEditCategory;
  final VoidCallback onCopyPath;

  const _DetailBody({
    required this.screenshot,
    required this.textExpanded,
    required this.onToggleText,
    required this.onOpenViewer,
    required this.onShare,
    required this.onShareText,
    required this.onEditCategory,
    required this.onCopyPath,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = screenshot.trimmedText ?? '';
    final hasText = screenshot.hasExtractedText;
    final isLongText = screenshot.hasLongText;
    final catColor = screenshotCategoryStyle(screenshot.categoryDisplay).color;
    final sizeLabel = screenshot.hasFileSize
        ? screenshot.fileSizeBytes.toReadableFileSize()
        : 'Unknown';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(SBSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Screenshot preview. The gesture target is announced as a button;
          // the raw image alone gave screen readers no hint that tapping it
          // opens the fullscreen viewer.
          Semantics(
            button: true,
            label: 'Open screenshot fullscreen',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onOpenViewer,
              child: SbCard(
                padding: EdgeInsets.zero,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(SBRadius.xl),
                  child: Semantics(
                    button: true,
                    label: 'View fullscreen',
                    child: SbFileImage(
                      path: screenshot.filePath,
                      decodeWidth: _previewDecodeWidth,
                      width: double.infinity,
                      height: 300,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Container(
                        height: 200,
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Center(
                          child: Icon(Icons.broken_image_rounded, size: 64),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: SBSpacing.xxl),

          // Info section — formatted date/size from the shared utils.
          SbCard(
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.label_rounded,
                  label: 'Category',
                  value: screenshot.categoryDisplay,
                  valueColor: catColor,
                  trailing: IconButton(
                    key: const Key('editScreenshotCategory'),
                    tooltip: 'Change category',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_outlined, size: SBSizes.iconSm),
                    onPressed: onEditCategory,
                  ),
                ),
                const Divider(height: SBSpacing.xxl),
                _InfoRow(
                  icon: screenshot.isProcessed
                      ? Icons.check_circle_rounded
                      : Icons.hourglass_empty_rounded,
                  label: 'Status',
                  value: screenshot.isProcessed ? 'Processed' : 'Pending OCR',
                  valueColor: screenshot.isProcessed
                      ? AppColors.successFor(Theme.of(context).brightness)
                      : Theme.of(context).colorScheme.tertiary,
                ),
                const Divider(height: SBSpacing.xxl),
                _InfoRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Taken',
                  value: screenshot.createdAt.toRelativeString(),
                ),
                const Divider(height: SBSpacing.xxl),
                _InfoRow(
                  icon: Icons.sd_card_outlined,
                  label: 'File size',
                  value: sizeLabel,
                  trailing: IconButton(
                    key: const Key('copyScreenshotPath'),
                    tooltip: 'Copy file path',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.copy_all_rounded,
                      size: SBSizes.iconSm,
                    ),
                    onPressed: onCopyPath,
                  ),
                ),
                if (screenshot.isExpense) ...[
                  const Divider(height: SBSpacing.xxl),
                  _InfoRow(
                    icon: Icons.currency_rupee_rounded,
                    label: 'Expense',
                    value: 'Contains expense data',
                    valueColor: AppColors.successFor(
                      Theme.of(context).brightness,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: SBSpacing.xxl),

          // Detected expense data for this capture. The info card only says
          // "Contains expense data"; this section shows the amount, merchant
          // and category that the extractor actually stored.
          _LinkedExpenses(screenshotId: screenshot.id),
          _LinkedExpensesSpacing(screenshotId: screenshot.id),

          // Quick actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenViewer,
                  icon: const Icon(
                    Icons.fullscreen_rounded,
                    size: SBSizes.iconMd,
                  ),
                  label: const Text('Open Fullscreen'),
                ),
              ),
              const SizedBox(width: SBSpacing.md),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onShare,
                  icon: const Icon(Icons.share_rounded, size: SBSizes.iconMd),
                  label: const Text('Share'),
                ),
              ),
            ],
          ),
          const SizedBox(height: SBSpacing.xxl),

          // Extracted text: collapsed preview, expandable scrollable body.
          Row(
            children: [
              Expanded(
                child: Text(
                  'Extracted Text',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (hasText)
                IconButton(
                  key: const Key('shareTextButton'),
                  tooltip: 'Share text',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.ios_share_rounded,
                    size: SBSizes.iconSm,
                  ),
                  onPressed: onShareText,
                ),
              if (hasText)
                Padding(
                  padding: const EdgeInsets.only(right: SBSpacing.sm),
                  child: Text(
                    '${screenshot.textLength} chars',
                    key: const Key('extractedTextLength'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (isLongText)
                TextButton(
                  key: const Key('extractedTextToggle'),
                  onPressed: onToggleText,
                  child: Text(textExpanded ? 'Show less' : 'Show more'),
                ),
            ],
          ),
          const SizedBox(height: SBSpacing.md),
          SbCard(
            child: SizedBox(
              width: double.infinity,
              child: hasText
                  ? textExpanded
                        ? ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 320),
                            child: SingleChildScrollView(
                              key: const Key('extractedTextScroller'),
                              child: SelectableText(
                                text,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.6,
                                ),
                              ),
                            ),
                          )
                        : Text(
                            text,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.6,
                            ),
                          )
                  : Text(
                      'No text extracted yet',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.6,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: SBSpacing.xxxl),
        ],
      ),
    );
  }
}

/// The linked-expense section, hidden entirely when the screenshot produced
/// no expense (the common case) or the lookup fails.
class _LinkedExpenses extends ConsumerWidget {
  final int screenshotId;

  const _LinkedExpenses({required this.screenshotId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(expensesForScreenshotProvider(screenshotId));
    final expenses = async.valueOrNull;
    if (expenses == null || expenses.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Detected Expense', style: theme.textTheme.titleMedium),
        const SizedBox(height: SBSpacing.md),
        SbCard(
          child: Column(
            children: [
              for (var i = 0; i < expenses.length; i++) ...[
                if (i > 0) const Divider(height: SBSpacing.lg),
                _LinkedExpenseRow(expense: expenses[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Keeps the gap below [LinkedExpenses] from appearing when the section is
/// hidden (a SizedBox is always laid out, an empty Column is not).
class _LinkedExpensesSpacing extends ConsumerWidget {
  final int screenshotId;

  const _LinkedExpensesSpacing({required this.screenshotId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref
        .watch(expensesForScreenshotProvider(screenshotId))
        .valueOrNull;
    if (expenses == null || expenses.isEmpty) {
      return const SizedBox.shrink();
    }
    return const SizedBox(height: SBSpacing.xxl);
  }
}

class _LinkedExpenseRow extends ConsumerWidget {
  final ExpenseItem expense;

  const _LinkedExpenseRow({required this.expense});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Expense?'),
        content: Text(
          'Remove "${expense.merchantDisplay}" '
          '(${expense.amountDisplay}) from your expenses?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirmLinkedExpenseDelete'),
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
    try {
      await ref.read(deleteExpenseProvider(expense.id).future);
      if (!context.mounted) return;
      context.showSnack('Expense deleted.');
    } catch (error, stack) {
      ref.invalidate(deleteExpenseProvider(expense.id));
      debugPrint('[ScreenshotDetail] Expense delete failed: $error\n$stack');
      if (!context.mounted) return;
      context.showErrorSnack(
        'Could not delete this expense.',
        onRetry: () => _confirmDelete(context, ref),
      );
    }
  }

  Future<void> _showDetails(BuildContext context, WidgetRef ref) async {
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
                  // The amount shares the row with the merchant column; an
                  // unclamped large scale squeezed it out of the card.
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
              key: const Key('openExpenseFromScreenshot'),
              icon: Icons.receipt_long_rounded,
              label: 'Open in Expenses',
              onTap: () => context.push(
                '${AppRoutes.expenses}?search='
                '${Uri.encodeComponent(expense.merchantDisplay)}',
              ),
            ),
            const SizedBox(height: SBSpacing.sm),
            SbBottomSheetAction(
              key: const Key('deleteLinkedExpense'),
              icon: Icons.delete_outline_rounded,
              label: 'Delete expense',
              onTap: () => _confirmDelete(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: 'Open expense details',
      child: InkWell(
        key: Key('linkedExpense_${expense.id}'),
        borderRadius: BorderRadius.circular(SBRadius.sm),
        onTap: () => _showDetails(context, ref),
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
                size: SBSizes.iconMd,
                color: theme.colorScheme.primary,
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
                  Text(
                    '${expense.categoryDisplay} · ${expense.dateDisplay}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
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
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final Widget? trailing;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(SBSpacing.sm),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(SBRadius.sm),
          ),
          child: Icon(
            icon,
            size: SBSizes.iconMd,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(width: SBSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodySmall),
              const SizedBox(height: SBSpacing.xxs),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: valueColor ?? theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
