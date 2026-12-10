import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_pagination.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbPagination shows the current page and total', (tester) async {
    await tester.pumpWidget(
      _host(SbPagination(currentPage: 2, totalPages: 5, onPageChanged: (_) {})),
    );
    expect(find.text('Page 2 of 5'), findsOneWidget);
  });

  testWidgets('SbPagination requests the next page', (tester) async {
    int? requested;
    await tester.pumpWidget(
      _host(
        SbPagination(
          currentPage: 2,
          totalPages: 5,
          onPageChanged: (page) => requested = page,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Next page'));
    expect(requested, 3);
  });

  testWidgets('SbPagination requests the previous page', (tester) async {
    int? requested;
    await tester.pumpWidget(
      _host(
        SbPagination(
          currentPage: 2,
          totalPages: 5,
          onPageChanged: (page) => requested = page,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Previous page'));
    expect(requested, 1);
  });

  testWidgets('SbPagination disables back on the first page', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbPagination(
          currentPage: 1,
          totalPages: 3,
          onPageChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Previous page'));
    expect(calls, 0);
  });

  testWidgets('SbPagination disables forward on the last page', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbPagination(
          currentPage: 3,
          totalPages: 3,
          onPageChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Next page'));
    expect(calls, 0);
  });

  testWidgets('SbPagination disables both arrows on a single page', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbPagination(
          currentPage: 1,
          totalPages: 1,
          onPageChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Previous page'));
    await tester.tap(find.byTooltip('Next page'));
    expect(calls, 0);
  });

  testWidgets('SbPagination announces the page as a live region', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(SbPagination(currentPage: 1, totalPages: 2, onPageChanged: (_) {})),
    );
    expect(find.bySemanticsLabel('Page 1 of 2'), findsOneWidget);
  });
}
