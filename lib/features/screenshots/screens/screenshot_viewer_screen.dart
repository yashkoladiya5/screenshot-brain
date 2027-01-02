import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../shared/models/screenshot_model.dart';
import '../../categories/providers/category_provider.dart';
import '../models/screenshot_item.dart';
import '../providers/screenshot_provider.dart';

/// Fullscreen screenshot viewer with zoom, Hero transitions, a swipeable
/// category gallery, and share/delete overlay actions wired through the
/// existing screenshot providers.
class ScreenshotViewerScreen extends ConsumerWidget {
  final String screenshotId;
  final String? categoryName;

  const ScreenshotViewerScreen({
    super.key,
    required this.screenshotId,
    this.categoryName,
  });

  int get _parsedId => int.tryParse(screenshotId) ?? 0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showGallery = categoryName != null;
    final galleryAsync = showGallery
        ? ref.watch(screenshotsByCategoryProvider(categoryName!))
        : null;
    final singleAsync = !showGallery
        ? ref.watch(screenshotDetailProvider(_parsedId))
        : null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: showGallery
          ? _buildGallery(context, ref, galleryAsync!)
          : _buildSingle(context, ref, singleAsync!),
    );
  }

  /// Shared error surface tuned for the dark viewer: retry re-runs the
  /// watched query; close leaves the viewer.
  ///
  /// The exception detail goes to the console, not on screen — a raw
  /// `error.toString()` here used to render Isar/Riverpod stack traces with
  /// file paths to the user.
  Widget _errorView(
    BuildContext context, {
    required Object error,
    required StackTrace stack,
    required VoidCallback retry,
  }) {
    debugPrint('[ScreenshotViewer] Could not load view: $error\n$stack');
    return Column(
      children: [
        const _ViewerCloseButton(),
        Expanded(
          child: AppErrorWidget(
            title: 'Could not load this screenshot',
            message: "We couldn't load this screenshot. Please try again.",
            icon: Icons.broken_image_rounded,
            onRetry: retry,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: SBSpacing.xxl),
          child: TextButton(
            onPressed: () => AppRouter.popOrGoHome(context),
            child: const Text('Close', style: TextStyle(color: Colors.white70)),
          ),
        ),
      ],
    );
  }

  Widget _buildGallery(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<ScreenshotModel>> galleryAsync,
  ) {
    return galleryAsync.when(
      loading: () => const LoadingWidget(),
      error: (error, stack) => _errorView(
        context,
        error: error,
        stack: stack,
        retry: () =>
            ref.invalidate(screenshotsByCategoryProvider(categoryName!)),
      ),
      data: (screenshots) {
        if (screenshots.isEmpty) {
          return Column(
            children: [
              const _ViewerCloseButton(),
              const Expanded(
                child: EmptyStateWidget(
                  icon: Icons.broken_image_rounded,
                  title: 'No screenshots found',
                  semanticsLabel: 'No screenshots in this category',
                ),
              ),
            ],
          );
        }
        final initialIndex = screenshots.indexWhere((s) => s.id == _parsedId);
        return _GalleryPager(
          screenshots: screenshots,
          initialIndex: initialIndex >= 0 ? initialIndex : 0,
          categoryName: categoryName,
        );
      },
    );
  }

  Widget _buildSingle(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<ScreenshotItem?> singleAsync,
  ) {
    return singleAsync.when(
      loading: () => const LoadingWidget(),
      error: (error, stack) => _errorView(
        context,
        error: error,
        stack: stack,
        retry: () => ref.invalidate(screenshotDetailProvider(_parsedId)),
      ),
      data: (screenshot) {
        if (screenshot == null) {
          return const Column(
            children: [
              _ViewerCloseButton(),
              Expanded(
                child: EmptyStateWidget(
                  icon: Icons.image_not_supported_outlined,
                  title: 'Screenshot not found',
                ),
              ),
            ],
          );
        }
        return _ImageViewer(screenshot: screenshot);
      },
    );
  }
}

class _ViewerCloseButton extends StatelessWidget {
  const _ViewerCloseButton();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.centerLeft,
        child: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
          tooltip: 'Close',
          onPressed: () => AppRouter.popOrGoHome(context),
        ),
      ),
    );
  }
}

/// Overlay action row (share / delete) shared by the single and gallery
/// viewer modes; both call the same provider-backed mutations.
class _ViewerActions extends ConsumerStatefulWidget {
  final ScreenshotItem item;
  final VoidCallback? onDeleted;

  const _ViewerActions({required this.item, this.onDeleted});

  @override
  ConsumerState<_ViewerActions> createState() => _ViewerActionsState();
}

class _ViewerActionsState extends ConsumerState<_ViewerActions> {
  /// True while a delete confirmation or delete mutation is in flight.
  ///
  /// Without it a second tap on "Delete" opened a second dialog; confirming
  /// that one popped the already-popped route, and the resulting
  /// GoError('There is nothing to pop') surfaced as a bogus "Delete failed"
  /// snackbar on the screen the user had just landed on.
  bool _deleteRequested = false;

  /// Share taps are gated too: a double tap before the platform share sheet
  /// appears used to invoke share_plus twice for the same screenshot.
  bool _shareRequested = false;
  bool _shareTextRequested = false;
  int _shareEpoch = 0;
  int _shareTextEpoch = 0;

  ScreenshotItem get _item => widget.item;

  @override
  void didUpdateWidget(covariant _ViewerActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    // In gallery mode this row is reused as the pager swipes; a delete that
    // finished (or failed) on the previous screenshot must not leave the
    // button disabled for the newly current one.
    if (oldWidget.item.id != widget.item.id) {
      _deleteRequested = false;
      _shareEpoch++;
      _shareTextEpoch++;
      _shareRequested = false;
      _shareTextRequested = false;
    }
  }

  Future<void> _copyText() async {
    final text = (_item.extractedText ?? '').trim();
    if (text.isEmpty) return;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      context.showSnack('Extracted text copied.');
    } catch (error, stack) {
      // Clipboard access is unavailable on some embedded hosts; a failed copy
      // must not escape as an unhandled async error.
      debugPrint('[ScreenshotViewer] Copy failed: $error\n$stack');
      if (!mounted) return;
      context.showErrorSnack('Could not copy the text.');
    }
  }

  Future<void> _shareText() async {
    final text = (_item.extractedText ?? '').trim();
    if (text.isEmpty) return;
    if (_shareTextRequested) return;
    _shareTextRequested = true;
    final epoch = _shareTextEpoch;
    try {
      await Share.share(text, subject: 'Extracted text');
    } catch (error, stack) {
      debugPrint('[ScreenshotViewer] Share text failed: $error\n$stack');
      if (!mounted || epoch != _shareTextEpoch) return;
      context.showErrorSnack('Could not share the text.', onRetry: _shareText);
    } finally {
      if (epoch == _shareTextEpoch) _shareTextRequested = false;
    }
  }

  Future<void> _share() async {
    if (_shareRequested) return;
    _shareRequested = true;
    final epoch = _shareEpoch;
    try {
      await Share.shareXFiles([
        XFile(_item.filePath),
      ], text: _item.extractedText ?? '');
    } catch (error, stack) {
      // The capture can leave the gallery after the scan, and the platform
      // sheet fails on its own; both used to escape as an unhandled async
      // error with the tap appearing to do nothing.
      debugPrint('[ScreenshotViewer] Share failed: $error\n$stack');
      if (!mounted || epoch != _shareEpoch) return;
      context.showErrorSnack(
        'Could not share this screenshot.',
        onRetry: _share,
      );
    } finally {
      if (epoch == _shareEpoch) _shareRequested = false;
    }
  }

  Future<void> _confirmDelete() async {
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
      // Provider performs the DB delete and invalidates list/home itself.
      await ref.read(deleteScreenshotProvider(_item.id).future);
    } catch (error, stack) {
      _deleteRequested = false;
      // Drop the failed attempt so a second tap really retries instead of
      // replaying the cached AsyncError.
      ref.invalidate(deleteScreenshotProvider(_item.id));
      // The stack is the only part that says WHY the delete failed (locked
      // database, missing row, cascade error), and every other catch site in
      // the repo logs it.
      debugPrint('[ScreenshotViewer] Delete failed: $error\n$stack');
      if (!mounted) return;
      context.showErrorSnack(
        'Could not delete this screenshot.',
        onRetry: _confirmDelete,
      );
      return;
    }
    if (!mounted) return;
    _deleteRequested = false;
    widget.onDeleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final hasText = (_item.extractedText ?? '').trim().isNotEmpty;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('viewerCopyText'),
          icon: Icon(
            Icons.copy_all_rounded,
            color: hasText ? Colors.white : Colors.white38,
            size: 26,
          ),
          tooltip: hasText ? 'Copy text' : 'No text to copy',
          onPressed: hasText ? _copyText : null,
        ),
        IconButton(
          key: const Key('viewerDetails'),
          icon: const Icon(
            Icons.info_outline_rounded,
            color: Colors.white,
            size: 26,
          ),
          tooltip: 'Details',
          onPressed: () =>
              context.push(AppRoutes.screenshotDetail(_item.id.toString())),
        ),
        IconButton(
          key: const Key('viewerShareText'),
          icon: Icon(
            Icons.text_snippet_rounded,
            color: hasText ? Colors.white : Colors.white38,
            size: 26,
          ),
          tooltip: hasText ? 'Share text' : 'No text to share',
          onPressed: hasText ? _shareText : null,
        ),
        IconButton(
          icon: const Icon(Icons.share_rounded, color: Colors.white, size: 26),
          tooltip: 'Share',
          onPressed: _share,
        ),
        IconButton(
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: Colors.white,
            size: 26,
          ),
          tooltip: 'Delete',
          onPressed: _confirmDelete,
        ),
      ],
    );
  }
}

/// Adapts a [ScreenshotModel] row to the item shape the overlay actions use.
ScreenshotItem _itemFromModel(ScreenshotModel model) => ScreenshotItem(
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

class _GalleryPager extends ConsumerStatefulWidget {
  final List<ScreenshotModel> screenshots;
  final int initialIndex;
  final String? categoryName;

  const _GalleryPager({
    required this.screenshots,
    required this.initialIndex,
    required this.categoryName,
  });

  @override
  ConsumerState<_GalleryPager> createState() => _GalleryPagerState();
}

class _GalleryPagerState extends ConsumerState<_GalleryPager> {
  late PageController _pageController;
  late int _currentIndex;
  late List<ScreenshotModel> _items;

  @override
  void initState() {
    super.initState();
    _items = List.of(widget.screenshots);
    _currentIndex = widget.initialIndex.clamp(0, _items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _GalleryPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.screenshots, widget.screenshots)) return;
    // A delete or a rescan invalidates the family feeding this pager, so the
    // parent rebuilds with a shorter list while `_items` is still the copy
    // taken in initState: the pager kept rendering removed rows, and
    // `_currentIndex` could end up past the new end. Only the data is synced
    // here - no jumpToPage for a normal swipe, which would snap it back.
    final previousIndex = _currentIndex;
    _items = List.of(widget.screenshots);
    if (_items.isEmpty) return;
    if (_currentIndex >= _items.length) {
      _currentIndex = _items.length - 1;
    }
    // The PageController still points at the old page; when that page no
    // longer exists the viewport goes blank until the next swipe. Jump only
    // in the clamped case, after layout, so an in-flight swipe is untouched.
    if (previousIndex != _currentIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_currentIndex);
        }
      });
    }
  }

  void _onCurrentDeleted(int deletedId) {
    final index = _items.indexWhere((s) => s.id == deletedId);
    if (index < 0) return;
    _items.removeAt(index);
    if (_items.isEmpty) {
      // Pop outside setState and leave the list empty: rebuilding through
      // setState here used to index _items[_currentIndex] on the way out and
      // throw RangeError during the exit animation.
      AppRouter.popOrGoHome(context);
      return;
    }
    setState(() {
      _currentIndex = index.clamp(0, _items.length - 1);
    });
    _pageController.jumpToPage(_currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    final current = _items[_currentIndex];
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pageController,
          itemCount: _items.length,
          onPageChanged: (index) => setState(() => _currentIndex = index),
          itemBuilder: (context, index) {
            final screenshot = _items[index];
            return _ZoomableImage(
              filePath: screenshot.filePath,
              heroTag: index == widget.initialIndex
                  ? 'screenshot_${screenshot.id}'
                  : 'viewer_${screenshot.id}',
            );
          },
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 12,
          left: 0,
          right: 0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SBSpacing.sm),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  tooltip: 'Close',
                  onPressed: () => AppRouter.popOrGoHome(context),
                ),
                Expanded(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SBSpacing.md,
                        vertical: SBSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(SBRadius.lg),
                      ),
                      child: Semantics(
                        label:
                            'Screenshot ${_currentIndex + 1} of ${_items.length}',
                        excludeSemantics: true,
                        child: Text(
                          '${_currentIndex + 1} / ${_items.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _ViewerActions(
                  item: _itemFromModel(current),
                  onDeleted: () => _onCurrentDeleted(current.id),
                ),
              ],
            ),
          ),
        ),
        if (widget.categoryName != null)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 60,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  key: const Key('viewerCategoryChip'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: SBSpacing.md,
                    vertical: SBSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(SBRadius.lg),
                  ),
                  child: Text(
                    widget.categoryName!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ImageViewer extends ConsumerWidget {
  final ScreenshotItem screenshot;

  const _ImageViewer({required this.screenshot});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: _ZoomableImage(
            filePath: screenshot.filePath,
            heroTag: 'screenshot_${screenshot.id}',
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 12,
          left: 12,
          right: 12,
          child: Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                tooltip: 'Close',
                onPressed: () => AppRouter.popOrGoHome(context),
              ),
              const Spacer(),
              _ViewerActions(
                item: screenshot,
                onDeleted: () => AppRouter.popOrGoHome(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ZoomableImage extends StatefulWidget {
  final String filePath;
  final String heroTag;

  const _ZoomableImage({required this.filePath, required this.heroTag});

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<_ZoomableImage> {
  double _scale = 1.0;
  double _previousScale = 1.0;
  Offset _offset = Offset.zero;
  Offset _previousOffset = Offset.zero;

  @override
  void didUpdateWidget(covariant _ZoomableImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The gallery reuses this state slot when the viewed screenshot is
    // deleted and the next image slides into the same page index. Carrying
    // the old zoom and pan over left the new screenshot cropped and shifted.
    if (oldWidget.filePath != widget.filePath) {
      _scale = _minScale;
      _previousScale = _minScale;
      _offset = Offset.zero;
      _previousOffset = Offset.zero;
    }
  }

  void _onScaleStart(ScaleStartDetails details) {
    _previousScale = _scale;
    _previousOffset = _offset;
  }

  void _onScaleUpdate(ScaleUpdateDetails details, Size viewport) {
    setState(() {
      _scale = (_previousScale * details.scale).clamp(_minScale, _maxScale);
      final next = _previousOffset + details.focalPointDelta;
      // Clamp panning to the scaled image's overflow. Without this a pinch
      // and drag could push the screenshot entirely off-screen, leaving a
      // black canvas with no way back except the reset button.
      final maxX = (viewport.width * (_scale - 1)) / 2;
      final maxY = (viewport.height * (_scale - 1)) / 2;
      _offset = Offset(next.dx.clamp(-maxX, maxX), next.dy.clamp(-maxY, maxY));
    });
  }

  /// Below this the image is considered "at rest" and the pan offset is
  /// dropped, so a pinch back to 1x never leaves the image half off-screen.
  static const double _minScale = 1.0;
  static const double _maxScale = 4.0;
  static const double _doubleTapScale = 2.5;

  bool get _isZoomed => _scale > _minScale + 0.01;

  void _onScaleEnd(ScaleEndDetails details) {
    if (_scale <= _minScale) {
      setState(() {
        _scale = _minScale;
        _offset = Offset.zero;
      });
    }
  }

  /// Resets zoom and pan; wired to the "reset" affordance shown while zoomed.
  void _resetZoom() {
    setState(() {
      _scale = _minScale;
      _offset = Offset.zero;
    });
  }

  void _onDoubleTap() {
    setState(() {
      if (_isZoomed) {
        _scale = _minScale;
        _offset = Offset.zero;
      } else {
        _scale = _doubleTapScale;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        return Semantics(
          image: true,
          label:
              'Screenshot preview. Pinch to zoom, double tap to toggle zoom.',
          child: GestureDetector(
            onScaleStart: _onScaleStart,
            onScaleUpdate: (details) => _onScaleUpdate(details, viewport),
            onScaleEnd: _onScaleEnd,
            onDoubleTap: _onDoubleTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Hero(
                    tag: widget.heroTag,
                    child: Transform(
                      transform: Matrix4.identity()
                        ..translateByDouble(_offset.dx, _offset.dy, 0.0, 1.0)
                        ..scaleByDouble(_scale, _scale, 1.0, 1.0),
                      alignment: Alignment.center,
                      child: Image.file(
                        File(widget.filePath),
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.broken_image_rounded,
                          color: Colors.white54,
                          size: 64,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_isZoomed)
                  Positioned(
                    right: SBSpacing.md,
                    bottom: SBSpacing.xxl,
                    child: IconButton.filledTonal(
                      key: const Key('resetZoomButton'),
                      icon: const Icon(Icons.zoom_out_map_rounded),
                      tooltip: 'Reset zoom',
                      onPressed: _resetZoom,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
