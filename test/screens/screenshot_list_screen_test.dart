import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:screenshot_brain/core/widgets/empty_state_widget.dart';
import 'package:screenshot_brain/core/widgets/error_widget.dart';
import 'package:screenshot_brain/core/widgets/loading_widget.dart';
import 'package:screenshot_brain/features/categories/providers/category_provider.dart';
import 'package:screenshot_brain/features/screenshots/models/screenshot_item.dart';
import 'package:screenshot_brain/features/screenshots/providers/screenshot_provider.dart';
import 'package:screenshot_brain/services/connectivity_service.dart';
import 'package:screenshot_brain/features/screenshots/screens/screenshot_list_screen.dart';

/// 1x1 transparent PNG written to a temp dir so Image.file decodes cleanly.
late final Directory _tmpDir;
late final String _pngA;
late final String _pngB;
late final String _pngC;

ScreenshotItem _item({
  required int id,
  required String path,
  required String? category,
  bool isProcessed = true,
  int? fileSize = 1024,
}) => ScreenshotItem(
  id: id,
  filePath: path,
  category: category,
  createdAt: DateTime.now(),
  fileSize: fileSize,
  isProcessed: isProcessed,
);

List<Override> _overrides({
  required List<ScreenshotItem> items,
  Map<String, int> counts = const {'Bills': 2, 'Travel Tickets': 1},
  bool online = true,
  bool onWifi = true,
}) => [
  screenshotListProvider.overrideWith((ref) async => items),
  categoryCountsProvider.overrideWith((ref) async => counts),
  onlineStateProvider.overrideWith((ref) => Stream.value(online)),
  wifiStateProvider.overrideWith((ref) => Stream.value(onWifi)),
];

Widget _wrap(List<Override> overrides) => ProviderScope(
  overrides: overrides,
  child: const MaterialApp(home: ScreenshotListScreen()),
);

class _RecordingScanNotifier extends ScanScreenshotsNotifier {
  int scanCalls = 0;

  @override
  Future<ScanOutcome> scan() async {
    scanCalls++;
    return const ScanOutcome();
  }
}

void main() {
  setUpAll(() {
    _tmpDir = Directory.systemTemp.createTempSync('sb_list_test');
    const pngBase64 =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
    final bytes = base64Decode(pngBase64);
    for (final name in ['a.png', 'b.png', 'c.png']) {
      File('${_tmpDir.path}/$name').writeAsBytesSync(bytes);
    }
    _pngA = '${_tmpDir.path}/a.png';
    _pngB = '${_tmpDir.path}/b.png';
    _pngC = '${_tmpDir.path}/c.png';
  });

  tearDownAll(() => _tmpDir.deleteSync(recursive: true));

  group('ScreenshotListScreen', () {
    testWidgets('renders the shared LoadingWidget while the query runs', (
      tester,
    ) async {
      final gate = Completer<List<ScreenshotItem>>();
      final items = [_item(id: 1, path: _pngA, category: 'Bills')];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            screenshotListProvider.overrideWith((ref) => gate.future),
            categoryCountsProvider.overrideWith((ref) async => const {}),
          ],
          child: const MaterialApp(home: ScreenshotListScreen()),
        ),
      );
      await tester.pump();

      expect(find.byType(LoadingWidget), findsOneWidget);
      expect(find.text('Loading screenshots...'), findsOneWidget);

      // Resolve before teardown so nothing dangles.
      gate.complete(items);
      await tester.pumpAndSettle();
      expect(find.byType(LoadingWidget), findsNothing);
    });

    testWidgets('errors surface through AppErrorWidget and retry re-runs '
        'the query (no more swallowed failures)', (tester) async {
      var attempts = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            screenshotListProvider.overrideWith((ref) async {
              attempts++;
              throw StateError('isar closed');
            }),
            categoryCountsProvider.overrideWith((ref) async => const {}),
          ],
          child: const MaterialApp(home: ScreenshotListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(
        find.text("We couldn't load your screenshots. Please try again."),
        findsOneWidget,
      );
      // Was a defect: this asserted the raw 'isar closed' dump on screen.
      expect(find.textContaining('isar closed'), findsNothing);

      await tester.tap(find.byKey(const Key('appErrorRetryButton')));
      await tester.pumpAndSettle();

      expect(attempts, greaterThan(1));
    });

    testWidgets('renders tiles plus repository-fed category filter chips', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills'),
        _item(id: 3, path: _pngC, category: 'Travel Tickets'),
      ];
      await tester.pumpWidget(_wrap(_overrides(items: items)));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('categoryFilterChips')), findsOneWidget);
      expect(find.text('All (3)'), findsOneWidget);
      expect(find.text('Bills (2)'), findsOneWidget);
      expect(find.text('Travel Tickets (1)'), findsOneWidget);
      // Tiles render the raw category labels (chips carry the counts, so the
      // bare 'Bills' texts come only from the grid).
      expect(find.text('Bills'), findsNWidgets(2));
    });

    testWidgets('selecting a chip filters the grid and clears again', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills'),
        _item(id: 3, path: _pngC, category: 'Travel Tickets'),
      ];
      await tester.pumpWidget(_wrap(_overrides(items: items)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Travel Tickets (1)'));
      await tester.pumpAndSettle();

      // Only the single Travel Tickets tile remains; Bills tiles are gone.
      expect(find.text('Travel Tickets'), findsOneWidget);
      expect(find.text('Bills'), findsNothing);

      await tester.tap(find.text('All (3)'));
      await tester.pumpAndSettle();
      expect(find.text('Bills'), findsNWidgets(2));
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'All (3)'))
            .selected,
        isTrue,
      );
    });

    testWidgets('filtered-to-empty shows a clear-filter empty state', (
      tester,
    ) async {
      final items = [_item(id: 1, path: _pngA, category: 'Bills')];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 1, 'Notes': 3})),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Notes (3)'));
      await tester.pumpAndSettle();

      expect(find.byType(EmptyStateWidget), findsOneWidget);
      expect(find.text('No Notes screenshots'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Bills'), findsNWidgets(1));
    });

    testWidgets('library-empty state triggers the scan provider action', (
      tester,
    ) async {
      final scanNotifier = _RecordingScanNotifier();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._overrides(items: const []),
            scanScreenshotsProvider.overrideWith(() => scanNotifier),
          ],
          child: const MaterialApp(home: ScreenshotListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptyStateWidget), findsOneWidget);
      expect(find.text('No Screenshots Yet'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Scan Now'));
      await tester.pump();
      expect(scanNotifier.scanCalls, 1);
    });

    // DEFECT PROOF: categoryCountsProvider buckets uncategorized rows
    // (category == null) into 'Other' via countByBucket, but the grid filter
    // compared the chip label against ScreenshotItem.categoryDisplay, which
    // renders those rows as 'Uncategorized'. Tapping 'Other (N)' therefore
    // hid the very rows the badge counted and showed a bogus empty state.
    testWidgets('Other chip filters with the same bucketing its badge counts', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: null),
      ];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 1, 'Other': 1})),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Other (1)'));
      await tester.pumpAndSettle();

      expect(find.byType(EmptyStateWidget), findsNothing);
      expect(find.text('Uncategorized'), findsOneWidget);
      expect(find.text('Bills'), findsNothing);

      // The All chip counts the repository buckets it filters over (2 here),
      // not the raw row count.
      await tester.tap(find.text('All (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Uncategorized'), findsOneWidget);
      expect(find.text('Bills'), findsOneWidget);
    });

    // DEFECT PROOF: onRefresh awaited screenshotListProvider.future directly,
    // so a reload that threw completed the RefreshIndicator callback with an
    // unhandled error — the spinner never closed and the failure surfaced as
    // an uncaught exception instead of the AppErrorWidget path.
    testWidgets('a failing pull-to-refresh lands on the error widget, not an '
        'unhandled exception with a hanging spinner', (tester) async {
      var calls = 0;
      final items = [_item(id: 1, path: _pngA, category: 'Bills')];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            screenshotListProvider.overrideWith((ref) async {
              calls++;
              if (calls > 1) throw StateError('refresh exploded');
              return items;
            }),
            categoryCountsProvider.overrideWith(
              (ref) async => const {'Bills': 1},
            ),
          ],
          child: const MaterialApp(home: ScreenshotListScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GridView), findsOneWidget);

      await tester.flingFrom(
        tester.getCenter(find.byType(GridView)),
        const Offset(0, 300),
        1200,
      );
      await tester.pumpAndSettle();

      expect(calls, greaterThan(1));
      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(
        find.text("We couldn't load your screenshots. Please try again."),
        findsOneWidget,
      );
      // Was a defect: this asserted the raw 'refresh exploded' dump on screen.
      expect(find.textContaining('refresh exploded'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    // DEFECT PROOF: every tile fed a full-resolution File image into the
    // widget tree (bare Image.file, no ResizeImage/memCache bound). A library
    // of hundreds of screenshots means hundreds of multi-megapixel bitmap
    // decodes for ~150px tiles; the grid must request a downsampled decode.
    testWidgets('tiles decode screenshots at thumbnail scale, not full size', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Travel Tickets'),
      ];
      await tester.pumpWidget(_wrap(_overrides(items: items)));
      await tester.pumpAndSettle();

      final tiles = tester.widgetList<Image>(
        find.descendant(
          of: find.byType(GridView),
          matching: find.byType(Image),
        ),
      );
      expect(tiles, isNotEmpty);
      for (final image in tiles) {
        expect(
          image.image,
          isA<ResizeImage>(),
          reason: 'unbounded full-resolution decode per tile',
        );
      }
    });

    testWidgets('the status query parameter preselects the filter', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills', isProcessed: false),
      ];
      final router = GoRouter(
        initialLocation: '/screenshots?status=pending',
        routes: [
          GoRoute(
            path: '/screenshots',
            builder: (_, _) => const ScreenshotListScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(items: items, counts: const {'Bills': 2}),
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('screenshotTile_1')), findsNothing);
      expect(find.byKey(const ValueKey('screenshotTile_2')), findsOneWidget);
    });

    testWidgets('selection taps provide haptic feedback', (tester) async {
      final haptics = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            // InkWell's own long-press feedback calls vibrate() with no
            // argument; record it without breaking the type contract.
            final type = call.arguments;
            haptics.add(type is String ? type : 'HapticFeedbackType.vibrate');
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills'),
      ];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 2})),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.byKey(const ValueKey('screenshotTile_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('screenshotTile_2')));
      await tester.pumpAndSettle();

      expect(haptics, contains('HapticFeedbackType.mediumImpact'));
      expect(haptics, contains('HapticFeedbackType.selectionClick'));
    });

    testWidgets('offline banner warns above the grid', (tester) async {
      final items = [_item(id: 1, path: _pngA, category: 'Bills')];
      await tester.pumpWidget(
        _wrap(
          _overrides(
            items: items,
            counts: const {'Bills': 1},
            online: false,
            onWifi: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('connectivityBanner')), findsOneWidget);
      expect(find.textContaining('You are offline'), findsOneWidget);
    });

    testWidgets('app-bar clear resets the active category and status', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills', isProcessed: false),
      ];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 2})),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('screenshotStatusFilter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('screenshotTile_1')), findsNothing);

      await tester.tap(find.byKey(const Key('clearScreenshotFilters')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('screenshotTile_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('screenshotTile_2')), findsOneWidget);
      expect(find.byKey(const Key('clearScreenshotFilters')), findsNothing);
    });

    testWidgets('grid density toggle shrinks the tiles', (tester) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills'),
      ];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 2})),
      );
      await tester.pumpAndSettle();

      final before = tester.getSize(
        find.byKey(const ValueKey('screenshotTile_1')),
      );
      await tester.tap(find.byKey(const Key('toggleGridDensity')));
      await tester.pumpAndSettle();
      final after = tester.getSize(
        find.byKey(const ValueKey('screenshotTile_1')),
      );

      expect(after.width, lessThan(before.width));
    });

    testWidgets('tile semantics include size and OCR status', (tester) async {
      final handle = tester.ensureSemantics();
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills', isProcessed: false),
      ];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 2})),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(RegExp(r'1\.0 KB, pending OCR')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'1\.0 KB, processed')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('pending screenshots carry a status badge', (tester) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills', isProcessed: false),
      ];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 2})),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pendingBadge_1')), findsNothing);
      expect(find.byKey(const Key('pendingBadge_2')), findsOneWidget);
    });

    testWidgets('status filter narrows the grid to pending or processed', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills', isProcessed: false),
      ];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 2})),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('screenshotStatusFilter')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('screenshotStatusCount_pending')),
            )
            .data,
        '1',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('screenshotStatusCount_processed')),
            )
            .data,
        '1',
      );

      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();

      expect(find.text('Screenshots (1)'), findsOneWidget);
      expect(find.byKey(const ValueKey('screenshotTile_1')), findsNothing);
      expect(find.byKey(const ValueKey('screenshotTile_2')), findsOneWidget);

      await tester.tap(find.byKey(const Key('screenshotStatusFilter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Processed'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('screenshotTile_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('screenshotTile_2')), findsNothing);
    });

    testWidgets('empty status result clears both filters', (tester) async {
      final items = [_item(id: 1, path: _pngA, category: 'Bills')];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 1})),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('screenshotStatusFilter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();

      expect(find.text('No pending screenshots'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('screenshotTile_1')), findsOneWidget);
    });

    testWidgets('system back cancels selection instead of popping', (
      tester,
    ) async {
      final items = [_item(id: 1, path: _pngA, category: 'Bills')];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 1})),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.byKey(const ValueKey('screenshotTile_1')));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Screenshots'), findsOneWidget);
      expect(find.byKey(const Key('exitScreenshotSelection')), findsNothing);
    });

    testWidgets('selection mode offers sharing the selected tiles', (
      tester,
    ) async {
      final items = [_item(id: 1, path: _pngA, category: 'Bills')];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 1})),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.byKey(const ValueKey('screenshotTile_1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shareSelectedScreenshots')), findsOneWidget);
    });

    testWidgets(
      'double tapping bulk share opens one platform sheet at a time',
      (tester) async {
        const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
        final calls = <MethodCall>[];
        final pending = <Completer<String?>>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          shareChannel,
          (call) {
            calls.add(call);
            final completer = Completer<String?>();
            pending.add(completer);
            return completer.future;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            shareChannel,
            null,
          ),
        );

        final items = [_item(id: 1, path: _pngA, category: 'Bills')];
        await tester.pumpWidget(
          _wrap(_overrides(items: items, counts: const {'Bills': 1})),
        );
        await tester.pumpAndSettle();
        await tester.longPress(find.byKey(const ValueKey('screenshotTile_1')));
        await tester.pumpAndSettle();

        final shareButton = find.byKey(const Key('shareSelectedScreenshots'));
        await tester.tap(shareButton);
        await tester.pump();
        expect(calls, hasLength(1));

        await tester.tap(shareButton, warnIfMissed: false);
        await tester.pump();
        expect(calls, hasLength(1));

        pending.single.complete('shared');
        await tester.pumpAndSettle();
        await tester.tap(shareButton);
        await tester.pump();
        expect(calls, hasLength(2));
        pending.last.complete('shared');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('long-press selects tiles and bulk delete removes them', (
      tester,
    ) async {
      final deleted = <Set<int>>[];
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills'),
      ];
      await tester.pumpWidget(
        _wrap([
          ..._overrides(items: items, counts: const {'Bills': 2}),
          deleteScreenshotsProvider.overrideWith((ref, ids) async {
            deleted.add(ids);
          }),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.byKey(const ValueKey('screenshotTile_1')));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('screenshotTile_2')));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('2.0 KB'), findsOneWidget);

      await tester.tap(find.byKey(const Key('deleteSelectedScreenshots')));
      await tester.pumpAndSettle();
      expect(find.text('Delete 2 screenshots?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirmBulkDelete')));
      await tester.pumpAndSettle();

      expect(deleted.single, {1, 2});
      expect(find.text('Screenshots'), findsOneWidget);
      expect(find.text('2 screenshots deleted.'), findsOneWidget);
    });

    testWidgets('double tapping bulk delete opens only one dialog', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills'),
      ];
      await tester.pumpWidget(
        _wrap([
          ..._overrides(items: items, counts: const {'Bills': 2}),
          deleteScreenshotsProvider.overrideWith((ref, ids) async {}),
        ]),
      );
      await tester.pumpAndSettle();
      await tester.longPress(find.byKey(const ValueKey('screenshotTile_1')));
      await tester.pumpAndSettle();

      final deleteButton = find.byKey(const Key('deleteSelectedScreenshots'));
      await tester.tap(deleteButton);
      await tester.tap(deleteButton, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('Delete 1 screenshot?'), findsOneWidget);
    });

    testWidgets('negative stored sizes are ignored in selected bytes', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills', fileSize: -2048),
        _item(id: 2, path: _pngB, category: 'Bills', fileSize: 1024),
      ];
      await tester.pumpWidget(
        _wrap([
          ..._overrides(items: items, counts: const {'Bills': 2}),
        ]),
      );
      await tester.pumpAndSettle();
      await tester.longPress(find.byKey(const ValueKey('screenshotTile_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('screenshotTile_2')));
      await tester.pumpAndSettle();

      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('1.0 KB'), findsOneWidget);
    });

    testWidgets('select-all toggles every visible tile and clears again', (
      tester,
    ) async {
      final items = [
        _item(id: 1, path: _pngA, category: 'Bills'),
        _item(id: 2, path: _pngB, category: 'Bills'),
      ];
      await tester.pumpWidget(
        _wrap(_overrides(items: items, counts: const {'Bills': 2})),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.byKey(const ValueKey('screenshotTile_1')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('selectAllScreenshots')));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.byKey(const Key('selectAllScreenshots')));
      await tester.pumpAndSettle();
      expect(find.text('Screenshots'), findsOneWidget);
    });

    testWidgets('sort menu reorders the grid without changing the filter', (
      tester,
    ) async {
      final older = ScreenshotItem(
        id: 1,
        filePath: _pngA,
        category: 'Bills',
        createdAt: DateTime.utc(2025, 1, 1),
        fileSize: 100,
        isProcessed: true,
      );
      final newer = ScreenshotItem(
        id: 2,
        filePath: _pngB,
        category: 'Notes',
        createdAt: DateTime.utc(2025, 2, 1),
        fileSize: 200,
        isProcessed: true,
      );
      await tester.pumpWidget(
        _wrap(
          _overrides(
            items: [newer, older],
            counts: const {'Bills': 1, 'Notes': 1},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Two tiles share one grid row, so reading order is left-to-right:
      // newest first puts Notes in the leading column.
      expect(
        tester.getTopLeft(find.text('Notes')).dx,
        lessThan(tester.getTopLeft(find.text('Bills')).dx),
      );

      await tester.tap(find.byKey(const Key('screenshotSortMenu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oldest first'));
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.text('Bills')).dx,
        lessThan(tester.getTopLeft(find.text('Notes')).dx),
      );
    });
  });
}
