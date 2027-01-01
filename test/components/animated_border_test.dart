import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_border.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

Finder _innerBuilder(WidgetTester tester) => find.descendant(
  of: find.byType(SbAnimatedBorder),
  matching: find.byType(AnimatedBuilder),
);

/// Widget tests for the animated border: rotating gradient, reduced-motion
/// static mode, NaN radius sanitizing and controller toggling.
void main() {
  testWidgets('renders child with rotating gradient when animated',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedBorder(
          child: SizedBox(width: 120, height: 80, child: Text('BORDERED')),
        ),
      ),
    );
    expect(find.text('BORDERED'), findsOneWidget);
    expect(_innerBuilder(tester), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('static mode and reduced motion skip the animation',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedBorder(
          animated: false,
          child: SizedBox(width: 120, height: 80, child: Text('STATIC')),
        ),
      ),
    );
    expect(_innerBuilder(tester), findsNothing);

    await tester.pumpWidget(
      _host(
        const SbAnimatedBorder(
          child: SizedBox(width: 120, height: 80, child: Text('STATIC')),
        ),
        disableAnimations: true,
      ),
    );
    expect(_innerBuilder(tester), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('static mode sanitises NaN border radius', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedBorder(
          animated: false,
          borderRadius: double.nan,
          child: SizedBox(width: 120, height: 80, child: Text('NAN')),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('toggling animated resumes and stops the controller',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedBorder(
          child: SizedBox(width: 120, height: 80, child: Text('TOGGLE')),
        ),
      ),
    );
    expect(_innerBuilder(tester), findsOneWidget);

    await tester.pumpWidget(
      _host(
        const SbAnimatedBorder(
          animated: false,
          child: SizedBox(width: 120, height: 80, child: Text('TOGGLE')),
        ),
      ),
    );
    expect(_innerBuilder(tester), findsNothing);

    await tester.pumpWidget(
      _host(
        const SbAnimatedBorder(
          child: SizedBox(width: 120, height: 80, child: Text('TOGGLE')),
        ),
      ),
    );
    expect(_innerBuilder(tester), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
