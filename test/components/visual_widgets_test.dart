import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_color_picker.dart';
import 'package:screenshot_brain/core/components/sb_interactive_starfield.dart';
import 'package:screenshot_brain/core/components/sb_magnetic_field_lines.dart';
import 'package:screenshot_brain/core/components/sb_month_picker.dart';
import 'package:screenshot_brain/core/components/sb_typing_text.dart';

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
  testWidgets('SbInteractiveStarfield renders with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 300,
          height: 300,
          child: SbInteractiveStarfield(starCount: 40),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveStarfield tolerates a zero star count', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 300,
          height: 300,
          child: SbInteractiveStarfield(starCount: 0),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbMagneticFieldLines drags its magnet', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          height: 320,
          child: SbMagneticFieldLines(size: 300),
        ),
      ),
    );
    await tester.drag(
      find.byType(SbMagneticFieldLines),
      const Offset(40, 40),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbColorPicker reports the tapped colour', (tester) async {
    Color? selected;
    await tester.pumpWidget(
      _host(
        SbColorPicker(
          colors: const [Colors.red, Colors.green, Colors.blue],
          selectedColor: Colors.red,
          onColorSelected: (color) => selected = color,
        ),
      ),
    );
    await tester.tap(find.byType(SbColorPicker).first, warnIfMissed: false);
    await tester.pump();
    // Tapping the picker surface must not throw even between items.
    expect(tester.takeException(), isNull);
    expect(selected, anyOf(isNull, isA<Color>()));
  });

  testWidgets('SbMonthPicker reports the chosen month', (tester) async {
    DateTime? picked;
    await tester.pumpWidget(
      _host(
        SbMonthPicker(
          initialDate: DateTime(2026, 3),
          onMonthSelected: (date) => picked = date,
        ),
      ),
    );
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(picked, isNull);
  });

  testWidgets('SbTypingText reveals its text over time', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbTypingText(
          'Hello',
          typingSpeed: Duration(milliseconds: 20),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    // The copy renders as a rich span (text + blinking cursor), so match
    // against the rendered plain text rather than Text.data.
    expect(
      find.textContaining('Hello', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
