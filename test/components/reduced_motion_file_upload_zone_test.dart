import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_file_upload_zone.dart';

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

/// Widget tests for the file upload zone: static upload state with reduced
/// motion, pulsing when motion is on and picker tap.
void main() {
  testWidgets('SbFileUploadZone holds still while uploading with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbFileUploadZone(onTap: () {}, isUploading: true),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbFileUploadZone pulses while uploading when motion is on', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbFileUploadZone(onTap: () {}, isUploading: true),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbFileUploadZone still opens the picker on tap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbFileUploadZone(onTap: () => taps++),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload File'));
    expect(taps, 1);
  });
}
