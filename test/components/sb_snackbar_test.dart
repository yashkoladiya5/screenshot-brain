import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_snackbar.dart';

Widget _host({required void Function(BuildContext context) onShow}) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => onShow(context),
            child: const Text('Show'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('SbSnackbar shows the message', (tester) async {
    await tester.pumpWidget(
      _host(onShow: (context) => SbSnackbar.show(context, message: 'Saved')),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('SbSnackbar shows an action and reports taps', (tester) async {
    var undos = 0;
    await tester.pumpWidget(
      _host(
        onShow: (context) => SbSnackbar.show(
          context,
          message: 'Deleted',
          actionLabel: 'Undo',
          onAction: () => undos++,
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    expect(undos, 1);
  });

  testWidgets('SbSnackbar omits a label-only dead action', (tester) async {
    await tester.pumpWidget(
      _host(
        onShow: (context) =>
            SbSnackbar.show(context, message: 'Done', actionLabel: 'Undo'),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('SbSnackbar hides the previous snackbar', (tester) async {
    await tester.pumpWidget(
      _host(
        onShow: (context) {
          SbSnackbar.show(context, message: 'First');
          SbSnackbar.show(context, message: 'Second');
        },
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets('SbSnackbar is a no-op without a ScaffoldMessenger', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            SbSnackbar.show(context, message: 'No messenger');
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
