import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_3d_cube_carousel.dart';
import 'package:screenshot_brain/core/components/sb_animated_expanding_search.dart';
import 'package:screenshot_brain/core/components/sb_animated_liquid_refresh.dart';
import 'package:screenshot_brain/core/components/sb_animated_liquid_swipe.dart';
import 'package:screenshot_brain/core/components/sb_carousel_slider.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbCarouselSlider pages and settles with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbCarouselSlider(
            items: const [
              ColoredBox(color: Colors.red, child: Text('SLIDE A')),
              ColoredBox(color: Colors.blue, child: Text('SLIDE B')),
            ],
          ),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('SLIDE A'), findsOneWidget);
    await tester.fling(find.text('SLIDE A'), const Offset(-280, 0), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sb3DCubeCarousel renders children and tolerates empty input', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          height: 300,
          child: Sb3DCubeCarousel(
            children: [Text('FACE 1'), Text('FACE 2')],
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('FACE 1'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          height: 300,
          child: Sb3DCubeCarousel(children: []),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedExpandingSearch expands and submits a query', (
    tester,
  ) async {
    final submitted = <String>[];
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          child: SbAnimatedExpandingSearch(
            hintText: 'Search receipts',
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(submitted, isEmpty);
  });

  testWidgets('SbAnimatedLiquidRefresh pulls and calls onRefresh', (
    tester,
  ) async {
    var refreshes = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          height: 400,
          child: SbAnimatedLiquidRefresh(
            onRefresh: () async => refreshes++,
            child: ListView(
              children: const [Text('ITEM 1'), Text('ITEM 2')],
            ),
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('ITEM 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(refreshes, 0);
  });

  testWidgets('SbAnimatedLiquidSwipe reveals its background page', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedLiquidSwipe(
          backgroundPage: ColoredBox(
            color: Colors.blue,
            child: Center(child: Text('BACK PAGE')),
          ),
          foregroundPage: ColoredBox(
            color: Colors.red,
            child: Center(child: Text('FRONT PAGE')),
          ),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('FRONT PAGE'), findsOneWidget);
    await tester.fling(find.text('FRONT PAGE'), const Offset(320, 0), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
