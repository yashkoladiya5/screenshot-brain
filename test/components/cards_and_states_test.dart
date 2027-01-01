import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_action_card.dart';
import 'package:screenshot_brain/core/components/sb_card.dart';
import 'package:screenshot_brain/core/components/sb_checkbox_card.dart';
import 'package:screenshot_brain/core/components/sb_empty_state.dart';
import 'package:screenshot_brain/core/components/sb_error_state.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for cards and state widgets: card taps/semantics, disabled
/// action and checkbox cards, empty state and error retry states.
void main() {
  testWidgets('SbCard forwards tap and long-press', (tester) async {
    var taps = 0;
    var longs = 0;
    await tester.pumpWidget(
      _host(
        SbCard(
          onTap: () => taps++,
          onLongPress: () => longs++,
          child: const Text('CARD BODY'),
        ),
      ),
    );
    await tester.tap(find.text('CARD BODY'));
    expect(taps, 1);
    await tester.longPress(find.text('CARD BODY'));
    expect(longs, 1);
  });

  testWidgets('SbCard exposes its semantic label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SbCard(
          semanticLabel: 'Summary card',
          child: Text('CARD BODY'),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Summary card')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('SbActionCard ignores taps while disabled', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbActionCard(
          title: 'Export',
          description: 'Create a CSV',
          icon: Icons.download,
          enabled: false,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Export'));
    expect(taps, 0);
    // The disabled state is dimmed, not just unresponsive.
    final opacity = tester.widget<Opacity>(find.byType(Opacity).first);
    expect(opacity.opacity, lessThan(1.0));
  });

  testWidgets('SbCheckboxCard toggles its value', (tester) async {
    var value = false;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbCheckboxCard(
            title: const Text('Include expenses'),
            value: value,
            onChanged: (next) => setState(() => value = next ?? false),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Include expenses'));
    await tester.pump();
    expect(value, isTrue);
  });

  testWidgets('SbCheckboxCard ignores taps while disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbCheckboxCard(
          title: const Text('Locked'),
          value: false,
          enabled: false,
          onChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.text('Locked'));
    expect(calls, 0);
  });

  testWidgets('SbEmptyState fires its action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbEmptyState(
          icon: Icons.search,
          title: 'No matches',
          subtitle: 'Try another query.',
          actionLabel: 'Clear',
          onAction: () => taps++,
        ),
      ),
    );
    expect(find.text('No matches'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    expect(taps, 1);
  });

  testWidgets('SbErrorState retries', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      _host(
        SbErrorState(
          message: 'Could not load',
          onRetry: () => retries++,
        ),
      ),
    );
    await tester.tap(find.text('Try Again'));
    expect(retries, 1);
  });

  testWidgets('SbErrorState hides the retry button without a callback', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbErrorState(message: 'Could not load')),
    );
    expect(find.text('Try Again'), findsNothing);
    expect(find.text('Could not load'), findsOneWidget);
  });
}
