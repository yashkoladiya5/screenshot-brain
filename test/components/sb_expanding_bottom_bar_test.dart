import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_expanding_bottom_bar.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

const _items = [
  SbExpandingBottomBarItem(
    icon: Icons.home_rounded,
    label: 'Home',
    activeColor: Colors.blue,
  ),
  SbExpandingBottomBarItem(
    icon: Icons.search_rounded,
    label: 'Search',
    activeColor: Colors.green,
  ),
  SbExpandingBottomBarItem(
    icon: Icons.person_rounded,
    label: 'Profile',
    activeColor: Colors.orange,
  ),
];

void main() {
  testWidgets('SbExpandingBottomBar renders every item', (tester) async {
    await tester.pumpWidget(
      _host(
        SbExpandingBottomBar(
          currentIndex: 0,
          onItemSelected: (_) {},
          items: _items,
        ),
      ),
    );
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('SbExpandingBottomBar reports the selected index', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      _host(
        SbExpandingBottomBar(
          currentIndex: 0,
          onItemSelected: (index) => selected = index,
          items: _items,
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.search_rounded));
    expect(selected, 1);
  });

  testWidgets('SbExpandingBottomBar marks the current item as selected', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbExpandingBottomBar(
          currentIndex: 1,
          onItemSelected: (_) {},
          items: _items,
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Search'));
    expect(node.hasFlag(SemanticsFlag.isSelected), isTrue);
  });

  testWidgets('SbExpandingBottomBar labels unselected items as buttons', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbExpandingBottomBar(
          currentIndex: 0,
          onItemSelected: (_) {},
          items: _items,
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Profile'));
    expect(node.hasFlag(SemanticsFlag.isButton), isTrue);
    expect(node.hasFlag(SemanticsFlag.isSelected), isFalse);
  });

  testWidgets('SbExpandingBottomBar stays still with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 400),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: Center(
              child: SbExpandingBottomBar(
                currentIndex: 0,
                onItemSelected: (_) {},
                items: _items,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
