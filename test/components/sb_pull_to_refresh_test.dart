import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_pull_to_refresh.dart';

Widget _list() => ListView.builder(
  physics: const AlwaysScrollableScrollPhysics(),
  itemCount: 20,
  itemBuilder: (_, i) => SizedBox(height: 48, child: Text('Row $i')),
);

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('SbPullToRefresh sanitizes indicator offsets', (tester) async {
    await tester.pumpWidget(
      _host(
        SbPullToRefresh(
          displacement: double.nan,
          edgeOffset: -20,
          onRefresh: () async {},
          child: _list(),
        ),
      ),
    );
    final indicator = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    expect(indicator.displacement, 40.0);
    expect(indicator.edgeOffset, 0.0);
  });

  testWidgets('SbPullToRefresh hides its label and ignores gestures when off', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var refreshes = 0;
    await tester.pumpWidget(
      _host(
        SbPullToRefresh(
          enabled: false,
          semanticsLabel: 'Reload screenshots',
          onRefresh: () async => refreshes++,
          child: _list(),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Reload screenshots'), findsNothing);
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(refreshes, 0);
    semantics.dispose();
  });

  testWidgets('SbPullToRefresh announces its label and refreshes when on', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var refreshes = 0;
    await tester.pumpWidget(
      _host(
        SbPullToRefresh(
          semanticsLabel: 'Reload screenshots',
          onRefresh: () async => refreshes++,
          child: _list(),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Reload screenshots'), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(refreshes, 1);
    semantics.dispose();
  });
}
