import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_action_sheet.dart';
import 'package:screenshot_brain/core/components/sb_bottom_nav.dart';
import 'package:screenshot_brain/core/components/sb_dialog.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: child),
);

/// Widget tests for dialogs and navigation: dialog confirm/cancel, action
/// sheet callbacks and disabled actions, bottom nav bounds.
void main() {
  testWidgets('SbDialog confirms and closes', (tester) async {
    var confirmed = 0;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => SbDialog.show(
              context: context,
              title: 'Delete?',
              content: const Text('This cannot be undone.'),
              confirmText: 'Delete',
              onConfirm: () => confirmed++,
            ),
            child: const Text('OPEN'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    expect(find.text('Delete?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(confirmed, 1);
    expect(find.text('Delete?'), findsNothing);
  });

  testWidgets('SbDialog cancels without confirming', (tester) async {
    var confirmed = 0;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => SbDialog.show(
              context: context,
              title: 'Discard?',
              content: const Text('Changes will be lost.'),
              cancelText: 'Keep',
              confirmText: 'Discard',
              onConfirm: () => confirmed++,
            ),
            child: const Text('OPEN'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(confirmed, 0);
    expect(find.text('Discard?'), findsNothing);
  });

  testWidgets('SbActionSheet runs the tapped action', (tester) async {
    var actioned = 0;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => SbActionSheet.show(
              context,
              title: 'Screenshot',
              actions: [
                SbActionSheetItem(
                  title: 'Share',
                  icon: Icons.share,
                  onTap: () => actioned++,
                ),
                SbActionSheetItem(
                  title: 'Delete',
                  icon: Icons.delete,
                  isDestructive: true,
                  onTap: () {},
                ),
              ],
            ),
            child: const Text('OPEN SHEET'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN SHEET'));
    await tester.pumpAndSettle();
    expect(find.text('Share'), findsOneWidget);
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(actioned, 1);
  });

  testWidgets('SbActionSheet ignores disabled actions', (tester) async {
    var actioned = 0;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => SbActionSheet.show(
              context,
              actions: [
                SbActionSheetItem(
                  title: 'Unavailable',
                  enabled: false,
                  onTap: () => actioned++,
                ),
              ],
            ),
            child: const Text('OPEN SHEET'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN SHEET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unavailable'));
    await tester.pumpAndSettle();
    expect(actioned, 0);
  });

  testWidgets('SbBottomNav reports destination taps', (tester) async {
    var index = 0;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbBottomNav(
            currentIndex: index,
            onTap: (next) => setState(() => index = next),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(index, 1);
  });

  testWidgets('SbBottomNav tolerates an out-of-range index', (tester) async {
    await tester.pumpWidget(
      _host(
        SbBottomNav(
          currentIndex: 42,
          onTap: (_) {},
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
