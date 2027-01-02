import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/theme/app_theme.dart';
import 'package:screenshot_brain/core/widgets/empty_state_widget.dart';
import 'package:screenshot_brain/features/search/providers/search_provider.dart';
import 'package:screenshot_brain/features/search/screens/search_screen.dart';
import 'package:screenshot_brain/shared/models/screenshot_model.dart';

late final Directory _tmpDir;
late final String _png;

ScreenshotModel _make({
  required String text,
  String? category,
  int id = 0,
  DateTime? createdAt,
  bool isProcessed = false,
}) {
  return ScreenshotModel()
    ..id = id
    ..filePath = _png
    ..extractedText = text
    ..category = category
    ..createdAt = createdAt ?? DateTime(2026, 1, 1)
    ..isProcessed = isProcessed;
}

/// True when some RichText in the tree renders [token] as its own span with
/// a highlight background — i.e. the query term is actually emphasised.
bool _highlightsToken(WidgetTester tester, String token) {
  for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
    final root = rich.text;
    if (root is! TextSpan) continue;
    var found = false;
    root.visitChildren((child) {
      if (child is TextSpan &&
          child.text?.toLowerCase() == token &&
          child.style?.backgroundColor != null) {
        found = true;
        return false;
      }
      return true;
    });
    if (found) return true;
  }
  return false;
}

void main() {
  late List<ScreenshotModel> seed;

  setUpAll(() {
    _tmpDir = Directory.systemTemp.createTempSync('sb_search_test');
    const pngBase64 =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
    File('${_tmpDir.path}/a.png').writeAsBytesSync(base64Decode(pngBase64));
    _png = '${_tmpDir.path}/a.png';
  });

  tearDownAll(() => _tmpDir.deleteSync(recursive: true));

  setUp(() {
    seed = [
      _make(
        text: 'Paid amount 500 via GPAY confirmed',
        category: 'UPI Receipts',
      ),
      _make(text: 'Selfie at the station', category: 'Notes'),
    ];
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        screenshotSearcherProvider.overrideWithValue(
          (query) async => filterScreenshotsByQuery(seed, query),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Widget wrap(ProviderContainer container, {Widget? screen}) =>
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ScreenshotBrainTheme.light,
          home: screen ?? const SearchScreen(),
        ),
      );

  group('SearchScreen', () {
    testWidgets('restores the persisted query into the text field', (
      tester,
    ) async {
      // The query survives in the global provider after leaving the screen;
      // reopening must show the same text in the field that produced the
      // visible results, not an empty box over stale results.
      final container = makeContainer();
      container.read(searchQueryProvider.notifier).state = 'gpay';

      await tester.pumpWidget(wrap(container));
      await tester.pump(const Duration(milliseconds: 400));

      final field = tester.widget<TextField>(
        find.byKey(const Key('searchInput')),
      );
      expect(field.controller, isNotNull);
      expect(
        field.controller!.text,
        'gpay',
        reason: 'empty field above results from an earlier query is a lie',
      );
    });

    testWidgets('clear button empties the field, the query and the results', (
      tester,
    ) async {
      final container = makeContainer();
      container.read(searchQueryProvider.notifier).state = 'gpay';

      await tester.pumpWidget(wrap(container));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.byKey(const Key('searchClearButton')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      expect(container.read(searchQueryProvider), '');
      final field = tester.widget<TextField>(
        find.byKey(const Key('searchInput')),
      );
      expect(field.controller!.text, isEmpty);
      expect(find.text('Suggestions'), findsOneWidget);
      expect(find.byType(EmptyStateWidget), findsNothing);
    });

    testWidgets('blank stored categories render as the Other bucket', (
      tester,
    ) async {
      seed = [_make(text: 'Ticket booking confirmed', category: '   ')];
      final container = makeContainer();
      container.read(searchQueryProvider.notifier).state = 'ticket';

      await tester.pumpWidget(wrap(container));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Other'), findsOneWidget);
      expect(find.text('Uncategorized'), findsNothing);
    });

    testWidgets('multi-word queries highlight every token separately', (
      tester,
    ) async {
      // Matching is per-token AND, so results can arrive without the exact
      // phrase ever occurring; the preview must still highlight each word.
      final container = makeContainer();
      container.read(searchQueryProvider.notifier).state = 'paid gpay';

      await tester.pumpWidget(wrap(container));
      await tester.pump(const Duration(milliseconds: 400));

      expect(_highlightsToken(tester, 'paid'), isTrue);
      expect(_highlightsToken(tester, 'gpay'), isTrue);
    });

    testWidgets('initialQuery seeds the field, provider and recents', (
      tester,
    ) async {
      final container = makeContainer();
      await tester.pumpWidget(
        wrap(container, screen: const SearchScreen(initialQuery: 'gpay')),
      );
      await tester.pump(const Duration(milliseconds: 400));

      final field = tester.widget<TextField>(
        find.byKey(const Key('searchInput')),
      );
      expect(field.controller!.text, 'gpay');
      expect(container.read(searchQueryProvider), 'gpay');
      expect(container.read(recentSearchesProvider), contains('gpay'));

      // Let the debounced search timer fire before teardown.
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets('category scope narrows results without wiping on type', (
      tester,
    ) async {
      seed = [
        _make(
          id: 1,
          text: 'paid gpay receipt',
          category: 'UPI Receipts',
        ),
        _make(
          id: 2,
          text: 'paid gpay note',
          category: 'Notes',
        ),
      ];
      final container = makeContainer();
      await tester.pumpWidget(
        wrap(
          container,
          screen: const SearchScreen(
            initialQuery: 'gpay',
            initialCategory: 'UPI Receipts',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('searchResult_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('searchResult_2')), findsNothing);
      expect(
        find.textContaining('in UPI Receipts'),
        findsOneWidget,
      );

      // Typing a new query keeps the category scope.
      await tester.enterText(find.byKey(const Key('searchInput')), 'paid');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('searchResult_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('searchResult_2')), findsNothing);

      // Clearing filters escapes the scope and reveals the other category.
      await tester.tap(find.byKey(const Key('clearSearchFilters')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('searchResult_2')), findsOneWidget);
    });

    testWidgets('scoped search with no matches explains the scope', (
      tester,
    ) async {
      final container = makeContainer();
      await tester.pumpWidget(
        wrap(
          container,
          screen: const SearchScreen(
            initialQuery: 'station',
            initialCategory: 'UPI Receipts',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('No Results in UPI Receipts'), findsOneWidget);
    });

    testWidgets('sort menu reorders results by capture date', (tester) async {
      seed = [
        _make(
          id: 1,
          text: 'station older bill',
          category: 'Bills',
          createdAt: DateTime(2026, 1, 1),
        ),
        _make(
          id: 2,
          text: 'station newer ticket',
          category: 'Travel Tickets',
          createdAt: DateTime(2026, 2, 1),
        ),
      ];
      final container = makeContainer();
      container.read(searchQueryProvider.notifier).state = 'station';

      await tester.pumpWidget(wrap(container));
      await tester.pump(const Duration(milliseconds: 400));

      // Newest first: the February row leads.
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('searchResult_2'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('searchResult_1'))).dy,
        ),
      );

      await tester.tap(find.byKey(const Key('searchSortMenu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oldest first'));
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.byKey(const ValueKey('searchResult_1'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('searchResult_2'))).dy,
        ),
      );
    });

    testWidgets('status filter narrows the results', (tester) async {
      seed = [
        _make(
          id: 1,
          text: 'station bill',
          category: 'Bills',
          isProcessed: true,
        ),
        _make(
          id: 2,
          text: 'station ticket',
          category: 'Travel Tickets',
          isProcessed: false,
        ),
      ];
      final container = makeContainer();
      container.read(searchQueryProvider.notifier).state = 'station';

      await tester.pumpWidget(wrap(container));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.byKey(const Key('searchStatusFilter')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('searchStatusCount_pending')))
            .data,
        '1',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('searchStatusCount_processed')))
            .data,
        '1',
      );
      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('searchResult_1')), findsNothing);
      expect(find.byKey(const ValueKey('searchResult_2')), findsOneWidget);

      await tester.tap(find.byKey(const Key('clearSearchFilters')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('searchResult_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('searchResult_2')), findsOneWidget);
    });

    testWidgets('category chips filter the result list', (tester) async {
      seed = [
        _make(id: 1, text: 'station bill total', category: 'Bills'),
        _make(id: 2, text: 'station ticket', category: 'Travel Tickets'),
      ];
      final container = makeContainer();
      container.read(searchQueryProvider.notifier).state = 'station';

      await tester.pumpWidget(wrap(container));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const ValueKey('searchResult_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('searchResult_2')), findsOneWidget);

      expect(find.text('All (2)'), findsOneWidget);
      expect(find.text('Bills (1)'), findsOneWidget);
      expect(find.text('Travel Tickets (1)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('searchCategoryChip_Bills')));
      await tester.pump();

      expect(find.byKey(const ValueKey('searchResult_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('searchResult_2')), findsNothing);

      await tester.tap(find.byKey(const Key('searchCategoryChip_All')));
      await tester.pump();

      expect(find.byKey(const ValueKey('searchResult_2')), findsOneWidget);
    });

    testWidgets('the results header clears the query', (tester) async {
      final container = makeContainer();
      container.read(searchQueryProvider.notifier).state = 'gpay';

      await tester.pumpWidget(wrap(container));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('searchResultCount')), findsOneWidget);

      await tester.tap(find.byKey(const Key('searchResultsClear')));
      await tester.pump();

      final field = tester.widget<TextField>(
        find.byKey(const Key('searchInput')),
      );
      expect(field.controller!.text, isEmpty);
      expect(container.read(searchQueryProvider), isEmpty);
      expect(find.byKey(const Key('searchResultCount')), findsNothing);

      // Let the debounced search timer fire before teardown.
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets('recent searches render and re-run on tap', (tester) async {
      final container = makeContainer();
      container.read(recentSearchesProvider.notifier).record('GPAY');

      await tester.pumpWidget(wrap(container));
      await tester.pump();

      expect(find.text('Recent searches'), findsOneWidget);
      expect(find.byKey(const Key('recentSearch_GPAY')), findsOneWidget);

      await tester.tap(find.byKey(const Key('recentSearch_GPAY')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(container.read(searchQueryProvider), 'GPAY');
      final field = tester.widget<TextField>(
        find.byKey(const Key('searchInput')),
      );
      expect(field.controller!.text, 'GPAY');
    });

    testWidgets('a recent search can be removed individually', (tester) async {
      final container = makeContainer();
      final notifier = container.read(recentSearchesProvider.notifier);
      notifier.record('gpay');
      notifier.record('invoice');

      await tester.pumpWidget(wrap(container));
      await tester.pump();

      final remove = find.byKey(const Key('removeRecentSearch_gpay'));
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pump();

      expect(container.read(recentSearchesProvider), ['invoice']);
      expect(find.byKey(const Key('recentSearch_gpay')), findsNothing);

      // Flush the Riverpod refresh scheduled by the settings write.
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets('clearing recent searches hides the row', (tester) async {
      final container = makeContainer();
      container.read(recentSearchesProvider.notifier).record('gpay');

      await tester.pumpWidget(wrap(container));
      await tester.pump();
      expect(find.text('Recent searches'), findsOneWidget);

      final clear = find.byKey(const Key('clearRecentSearches'));
      await tester.ensureVisible(clear);
      await tester.tap(clear);
      await tester.pump();

      expect(find.text('Recent searches'), findsNothing);
      expect(container.read(recentSearchesProvider), isEmpty);

      await tester.pump(const Duration(milliseconds: 400));
    });
  });
}
