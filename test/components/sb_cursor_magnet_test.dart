import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_cursor_magnet.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

Future<TestGesture> _mouse(WidgetTester tester) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await tester.pump();
  return gesture;
}

Matrix4 _magnetMatrix(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.byType(SbCursorMagnet),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform;

void main() {
  testWidgets('SbCursorMagnet fires taps and is a semantic button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbCursorMagnet(
          onPressed: () => taps++,
          child: const SizedBox(width: 100, height: 50, child: Text('Magnet')),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Magnet')), findsOneWidget);
    await tester.tap(find.text('Magnet'));
    await tester.pump();
    expect(taps, 1);
    semantics.dispose();
  });

  testWidgets('SbCursorMagnet keeps finite offsets when detection radius is 0', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbCursorMagnet(
          onPressed: () {},
          detectionRadius: 0,
          child: const SizedBox(width: 100, height: 50, child: Text('Magnet')),
        ),
      ),
    );
    final gesture = await _mouse(tester);
    await gesture.moveTo(
      tester.getTopLeft(find.byType(SbCursorMagnet)) + const Offset(5, 5),
    );
    await tester.pumpAndSettle();
    final matrix = _magnetMatrix(tester);
    expect(matrix.storage.every((v) => v.isFinite), isTrue);
    expect(matrix.storage[12], isNot(0.0));
  });

  testWidgets('SbCursorMagnet ignores hover with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbCursorMagnet(
          onPressed: () {},
          child: const SizedBox(width: 100, height: 50, child: Text('Magnet')),
        ),
        disableAnimations: true,
      ),
    );
    final gesture = await _mouse(tester);
    await gesture.moveTo(
      tester.getTopLeft(find.byType(SbCursorMagnet)) + const Offset(5, 5),
    );
    await tester.pumpAndSettle();
    final matrix = _magnetMatrix(tester);
    expect(matrix.storage[12], 0.0);
    expect(matrix.storage[13], 0.0);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
