import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_counter.dart';
import 'package:screenshot_brain/core/components/sb_credit_card.dart';
import 'package:screenshot_brain/core/components/sb_morphing_fab.dart';
import 'package:screenshot_brain/core/components/sb_swipeable_card.dart';

/// Coverage for the four remaining main widgets that had no tests:
/// SbAnimatedCounter, SbCreditCard, SbMorphingFab and SbSwipeableCard
/// (found by diffing the StatefulWidget/StatelessWidget surface of
/// lib/core/components against test/).
Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  group('remaining untested widgets', () {
    testWidgets('SbAnimatedCounter lands on its value', (tester) async {
      await tester.pumpWidget(
        _host(
          const SbAnimatedCounter(value: 42, prefix: '₹', suffix: '%'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('₹42%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbCreditCard masks all but the last four digits',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const SbCreditCard(
            cardNumber: '4111111111111111',
            cardHolder: 'JOHN DOE',
            expiryDate: '12/30',
          ),
        ),
      );
      await tester.pump();
      expect(find.text('•••• •••• •••• 1111'), findsOneWidget);
      expect(find.text('JOHN DOE'), findsOneWidget);

      await tester.pumpWidget(
        _host(
          const SbCreditCard(
            cardNumber: '4111111111111111',
            cardHolder: 'JANE DOE',
            expiryDate: '01/31',
            isMasked: false,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('4111 1111 1111 1111'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbCreditCard caps an overlong pasted number',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const SbCreditCard(
            cardNumber: '4111 1111 1111 1111 9999 extra',
            cardHolder: 'JOHN DOE',
            expiryDate: '12/30',
            isMasked: false,
          ),
        ),
      );
      await tester.pump();
      // Capped at the ISO 16-digit maximum, grouped in fours.
      expect(find.text('4111 1111 1111 1111'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbMorphingFab swaps its icon when toggled', (tester) async {
      await tester.pumpWidget(
        _host(
          SbMorphingFab(
            children: const [
              FloatingActionButton.small(
                heroTag: 'fab_a',
                onPressed: null,
                child: Icon(Icons.share),
              ),
              FloatingActionButton.small(
                heroTag: 'fab_b',
                onPressed: null,
                child: Icon(Icons.delete),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(find.byIcon(Icons.add), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbSwipeableCard dismisses on a start-to-end swipe',
        (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 320,
            height: 80,
            child: SbSwipeableCard(
              background: Container(color: Colors.red),
              onDismissed: () => dismissed++,
              child: Container(
                color: Colors.white,
                alignment: Alignment.center,
                child: const Text('swipe me'),
              ),
            ),
          ),
        ),
      );
      // No secondaryBackground, so the card dismisses start-to-end only.
      await tester.drag(
        find.text('swipe me'),
        const Offset(400, 0),
      );
      await tester.pumpAndSettle();
      expect(dismissed, 1);
      expect(tester.takeException(), isNull);
    });
  });
}