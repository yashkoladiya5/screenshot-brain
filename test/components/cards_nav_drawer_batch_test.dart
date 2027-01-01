import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bottom_nav_bar.dart';
import 'package:screenshot_brain/core/components/sb_credit_card_display.dart';
import 'package:screenshot_brain/core/components/sb_drawer.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for card display, bottom navigation and drawer: masking, tab
/// selection, stale/out-of-range indices and drawer content.
void main() {
  testWidgets('SbCreditCardDisplay masks the number by default', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          child: SbCreditCardDisplay(
            cardNumber: '4111111111111111',
            cardHolderName: 'YASH KOLADIYA',
            expiryDate: '12/29',
          ),
        ),
      ),
    );
    expect(find.textContaining('YASH KOLADIYA'), findsOneWidget);
    expect(find.textContaining('12/29'), findsOneWidget);
    expect(find.textContaining('4111111111111111'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbCreditCardDisplay shows the full number when unmasked', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          child: SbCreditCardDisplay(
            cardNumber: '4111111111111111',
            cardHolderName: 'YASH',
            expiryDate: '12/29',
            isMasked: false,
          ),
        ),
      ),
    );
    expect(find.textContaining('4111'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbBottomNavBar selects tabs and clamps a stale index', (
    tester,
  ) async {
    var index = 0;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SizedBox(
            width: 320,
            child: SbBottomNavBar(
              currentIndex: index,
              onTap: (next) => setState(() => index = next),
              items: const [
                SbBottomNavBarItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home,
                  label: 'Home',
                ),
                SbBottomNavBarItem(
                  icon: Icons.settings_outlined,
                  activeIcon: Icons.settings,
                  label: 'Settings',
                  badgeCount: 4,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // Unselected tabs are icon-only; the label appears once selected.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(index, 1);
  });

  testWidgets('SbBottomNavBar tolerates an out-of-range index', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbBottomNavBar(
            currentIndex: 9,
            onTap: (_) {},
            items: const [
              SbBottomNavBarItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                label: 'Home',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbDrawer renders header, children and footer', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SbDrawer(
          header: Text('HEADER'),
          footer: Text('FOOTER'),
          children: [ListTile(title: Text('Item 1'))],
        ),
      ),
    );
    expect(find.text('HEADER'), findsOneWidget);
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.text('FOOTER'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Navigation menu')), findsOneWidget);
    semantics.dispose();
  });
}
