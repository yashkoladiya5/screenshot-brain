import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_tilt_image.dart';

/// A valid 1x1 transparent PNG, enough for Image to decode in tests.
final Uint8List _pixel = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, //
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, //
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, //
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, //
  0x42, 0x60, 0x82,
]);

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 500),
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

Matrix4 _matrix(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.byType(SbTiltImage),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform;

void main() {
  testWidgets('SbTiltImage tilts on hover and renders its caption', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbTiltImage(
          image: MemoryImage(_pixel),
          width: 200,
          height: 200,
          caption: 'Receipt',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Receipt'), findsOneWidget);
    final before = _matrix(tester);
    final gesture = await _mouse(tester);
    await gesture.moveTo(
      tester.getTopLeft(find.byType(SbTiltImage)) + const Offset(30, 30),
    );
    await tester.pumpAndSettle();
    final after = _matrix(tester);
    expect(after.storage.every((v) => v.isFinite), isTrue);
    expect(after, isNot(equals(before)));
  });

  testWidgets('SbTiltImage ignores hover with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbTiltImage(image: MemoryImage(_pixel), width: 200, height: 200),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    final before = _matrix(tester);
    final gesture = await _mouse(tester);
    await gesture.moveTo(
      tester.getTopLeft(find.byType(SbTiltImage)) + const Offset(30, 30),
    );
    await tester.pumpAndSettle();
    expect(_matrix(tester), equals(before));
    expect(tester.binding.hasScheduledFrame, isFalse);
    final tween = tester.widget<TweenAnimationBuilder<Matrix4>>(
      find.descendant(
        of: find.byType(SbTiltImage),
        matching: find.byType(TweenAnimationBuilder<Matrix4>),
      ),
    );
    expect(tween.duration, Duration.zero);
  });

  testWidgets('SbTiltImage ignores hover on zero-size layout', (tester) async {
    await tester.pumpWidget(
      _host(SbTiltImage(image: MemoryImage(_pixel), width: 0, height: 0)),
    );
    await tester.pumpAndSettle();
    final gesture = await _mouse(tester);
    await gesture.moveTo(tester.getCenter(find.byType(SbTiltImage)));
    await tester.pumpAndSettle();
    final matrix = _matrix(tester);
    expect(matrix.storage.every((v) => v.isFinite), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbTiltImage sanitizes non-finite dimensions', (tester) async {
    await tester.pumpWidget(
      _host(
        SbTiltImage(
          image: MemoryImage(_pixel),
          width: double.nan,
          height: double.nan,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(SbTiltImage)), const Size(0, 0));
  });
}
