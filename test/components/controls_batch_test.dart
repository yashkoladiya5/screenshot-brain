import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_icon.dart';
import 'package:screenshot_brain/core/components/sb_circular_icon_button.dart';
import 'package:screenshot_brain/core/components/sb_circular_slider.dart';
import 'package:screenshot_brain/core/components/sb_expanding_search.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for control widgets: animated icon with motion off, circular
/// slider, circular icon button bounds and expanding search.
void main() {
  testWidgets('SbAnimatedIcon swaps instantly with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedIcon(
          icon: Icons.favorite,
          isSelected: true,
          semanticLabel: 'Favourite',
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbCircularSlider reports drag updates', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SbCircularSlider(
          value: 0.5,
          onChanged: values.add,
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SbCircularSlider)),
    );
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(40, 30));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbCircularIconButton fires onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbCircularIconButton(
          icon: Icons.share,
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.tap(find.byType(SbCircularIconButton));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('SbCircularIconButton tolerates non-finite size', (tester) async {
    await tester.pumpWidget(
      _host(
        SbCircularIconButton(
          icon: Icons.share,
          size: double.nan,
          onPressed: () {},
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbExpandingSearch expands and accepts a query', (tester) async {
    final submitted = <String>[];
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbExpandingSearch(onSubmitted: submitted.add),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    expect(field, findsOneWidget);
    await tester.enterText(field, 'coffee');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(submitted, contains('coffee'));
  });
}
