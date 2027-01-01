import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bottom_nav_bar_item.dart';
import 'package:screenshot_brain/core/components/sb_credit_card_widget.dart';
import 'package:screenshot_brain/core/components/sb_expandable_text.dart';
import 'package:screenshot_brain/core/components/sb_progress_button.dart';
import 'package:screenshot_brain/core/components/sb_stretchy_header.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

/// Widget tests for core components: expandable text, stretchy header,
/// progress button reset, nav bar item and credit card mask/reveal.
void main() {
  testWidgets('SbExpandableText expands and collapses', (tester) async {
    final states = <bool>[];
    await tester.pumpWidget(
      _host(
        SbExpandableText(
          text: 'A very long body of text. ' * 8,
          onExpandedChanged: states.add,
        ),
      ),
    );
    expect(find.text('Read More'), findsOneWidget);
    await tester.tap(find.text('Read More'));
    await tester.pumpAndSettle();
    expect(states, [true]);
    expect(find.text('Show Less'), findsOneWidget);
  });

  testWidgets('SbExpandableText collapses when text shrinks', (tester) async {
    await tester.pumpWidget(
      _host(SbExpandableText(text: 'Long text. ' * 20)),
    );
    await tester.tap(find.text('Read More'));
    await tester.pumpAndSettle();
    // Swap in short text: it fits, so no expand affordance is needed.
    await tester.pumpWidget(_host(const SbExpandableText(text: 'Short.')));
    await tester.pump();
    expect(find.text('Short.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStretchyHeader keeps its body scrollable', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          height: 500,
          child: SbStretchyHeader(
            expandedHeight: 200,
            collapsedHeight: 80,
            header: const ColoredBox(color: Colors.blue),
            body: Column(
              children: const [Text('HEADER BODY ROW')],
            ),
          ),
        ),
      ),
    );
    expect(find.text('HEADER BODY ROW'), findsOneWidget);
    await tester.fling(find.text('HEADER BODY ROW'), const Offset(0, -200), 800);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbProgressButton runs success then resets', (tester) async {
    await tester.pumpWidget(
      _host(
        SbProgressButton(
          onPressed: () async {},
          width: 220,
        ),
      ),
    );
    await tester.tap(find.text('Submit'));
    // Shrink animation, async callback, success colour, expand and reset all
    // run in sequence.
    await tester.pumpAndSettle(const Duration(seconds: 4));
    expect(find.text('Done!'), findsOneWidget);
  });

  testWidgets('SbBottomNavBarItem builds a NavigationDestination', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) {
            final destination = const SbBottomNavBarItem(
              label: 'Inbox',
              icon: Icons.inbox_outlined,
              badgeCount: 5,
            ).toNavigationDestination(context);
            expect(destination.label, 'Inbox');
            expect(destination.tooltip, 'Inbox, 5 unread');
            return const SizedBox();
          },
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbCreditCardWidget masks and reveals the number', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: SbCreditCardWidget(
            cardNumber: '4111111111111111',
            cardHolder: 'YASH',
            expiryDate: '12/29',
          ),
        ),
      ),
    );
    expect(find.textContaining('•••'), findsWidgets);
    expect(find.textContaining('4111111111111111'), findsNothing);

    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: SbCreditCardWidget(
            cardNumber: '4111111111111111',
            cardHolder: 'YASH',
            expiryDate: '12/29',
            isObscured: false,
          ),
        ),
      ),
    );
    expect(find.textContaining('4111'), findsWidgets);
  });
}
