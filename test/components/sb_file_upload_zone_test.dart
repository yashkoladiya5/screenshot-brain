import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_file_upload_zone.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbFileUploadZone renders its copy', (tester) async {
    await tester.pumpWidget(
      _host(
        SbFileUploadZone(
          title: 'Upload receipt',
          subtitle: 'Tap to choose a file',
          onTap: () {},
        ),
      ),
    );
    expect(find.text('Upload receipt'), findsOneWidget);
    expect(find.text('Tap to choose a file'), findsOneWidget);
  });

  testWidgets('SbFileUploadZone reports taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(SbFileUploadZone(onTap: () => taps++)),
    );
    await tester.tap(find.byType(SbFileUploadZone));
    expect(taps, 1);
  });

  testWidgets('SbFileUploadZone shows rounded upload progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbFileUploadZone(
          isUploading: true,
          uploadProgress: 0.426,
          onTap: () {},
        ),
      ),
    );
    expect(find.text('43% complete'), findsOneWidget);
    final bar = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(bar.value, closeTo(0.426, 1e-9));
  });

  testWidgets('SbFileUploadZone clamps out-of-range progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbFileUploadZone(
          isUploading: true,
          uploadProgress: 1.7,
          onTap: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('100% complete'), findsOneWidget);
    final bar = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(bar.value, 1.0);
  });

  testWidgets('SbFileUploadZone exposes its purpose to semantics', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbFileUploadZone(
          title: 'Upload receipt',
          subtitle: 'Tap to choose a file',
          onTap: () {},
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Upload receipt. Tap to choose a file'),
      findsOneWidget,
    );
  });

  testWidgets('SbFileUploadZone ignores taps while uploading', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbFileUploadZone(
          isUploading: true,
          uploadProgress: 0.5,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.byType(SbFileUploadZone));
    expect(taps, 0);
  });
}
