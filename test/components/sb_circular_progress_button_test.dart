import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_circular_progress_button.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbCircularProgressButton renders its icon and fires', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbCircularProgressButton(
          onPressed: () => taps++,
          semanticLabel: 'Next',
        ),
      ),
    );
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    await tester.tap(find.byType(SbCircularProgressButton));
    expect(taps, 1);
  });

  testWidgets('SbCircularProgressButton exposes its label', (tester) async {
    await tester.pumpWidget(
      _host(
        SbCircularProgressButton(
          onPressed: () {},
          semanticLabel: 'Continue',
        ),
      ),
    );
    expect(find.bySemanticsLabel('Continue'), findsOneWidget);
  });

  testWidgets('SbCircularProgressButton ignores taps while loading', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbCircularProgressButton(
          onPressed: () => taps++,
          isLoading: true,
        ),
      ),
    );
    await tester.tap(find.byType(SbCircularProgressButton));
    expect(taps, 0);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
  });

  testWidgets('SbCircularProgressButton swaps the icon for a spinner', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbCircularProgressButton(onPressed: () {}, isLoading: true),
      ),
    );
    expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
  });
}
