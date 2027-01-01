import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glass_dropdown.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

const _items = [
  SbGlassDropdownItem(value: 'a', label: 'Option A'),
  SbGlassDropdownItem(value: 'b', label: 'Option B'),
];

/// Widget tests for the glass dropdown: open/select, duplicate-open guard and
/// overlay cleanup on close.
void main() {
  testWidgets('SbGlassDropdown opens and reports the selected value', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      _host(
        SbGlassDropdown<String>(
          items: _items,
          onChanged: (value) => selected = value,
        ),
      ),
    );
    expect(find.text('Select an option'), findsOneWidget);

    await tester.tap(find.byType(SbGlassDropdown<String>));
    await tester.pumpAndSettle();
    expect(find.text('Option A'), findsOneWidget);

    await tester.tap(find.text('Option B'));
    await tester.pumpAndSettle();
    expect(selected, 'b');
  });

  testWidgets('SbGlassDropdown ignores a double open tap', (tester) async {
    await tester.pumpWidget(
      _host(
        SbGlassDropdown<String>(items: _items, onChanged: (_) {}),
      ),
    );
    await tester.tap(find.byType(SbGlassDropdown<String>));
    await tester.pump();
    // The second tap lands on the open menu's scrim and closes it again;
    // crucially it must not insert a second overlay entry.
    await tester.tap(find.byType(SbGlassDropdown<String>));
    await tester.pumpAndSettle();
    expect(find.text('Option A'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGlassDropdown closes without leaving an overlay behind', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbGlassDropdown<String>(items: _items, onChanged: (_) {}),
      ),
    );
    await tester.tap(find.byType(SbGlassDropdown<String>));
    await tester.pumpAndSettle();
    expect(find.text('Option A'), findsOneWidget);

    // Tap the scrim to close.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Option A'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
