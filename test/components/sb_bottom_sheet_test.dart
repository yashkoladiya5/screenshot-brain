import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bottom_sheet.dart';

Widget _host({required void Function(BuildContext) onPressed}) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => onPressed(context),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('SbBottomSheet', () {
    testWidgets('shows the title and closes on the close button',
        (tester) async {
      await tester.pumpWidget(
        _host(
          onPressed: (context) => SbBottomSheet.show<void>(
            context: context,
            title: 'Filters',
            child: const Text('sheet body'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('sheet body'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('sheet body'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fires onClosed after the sheet is dismissed', (tester) async {
      var closed = 0;
      await tester.pumpWidget(
        _host(
          onPressed: (context) => SbBottomSheet.show<void>(
            context: context,
            title: 'Filters',
            onClosed: () => closed++,
            child: const Text('sheet body'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(closed, 0);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(closed, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders without a title (close button still shown)',
        (tester) async {
      await tester.pumpWidget(
        _host(
          onPressed: (context) => SbBottomSheet.show<void>(
            context: context,
            child: const Text('body only'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('body only'), findsOneWidget);
      expect(find.byTooltip('Close'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
