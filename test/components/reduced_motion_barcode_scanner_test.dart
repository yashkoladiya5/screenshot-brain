import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_barcode_scanner.dart';

Widget _host(Widget child, {required bool disableAnimations}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 400),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

/// Widget tests for the animated barcode scanner: parked laser with reduced
/// motion and sweeping when motion is allowed.
void main() {
  testWidgets('SbAnimatedBarcodeScanner parks its laser with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedBarcodeScanner(isScanning: true, scannerSize: 160),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedBarcodeScanner sweeps when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedBarcodeScanner(isScanning: true, scannerSize: 160),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
