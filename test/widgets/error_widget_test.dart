import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/widgets/error_widget.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for the error widget: announcements, retry wiring, compact
/// mode, collapsible details and copy callback.
void main() {
  testWidgets('announces the title and message and wires the retry action',
      (tester) async {
    final handle = tester.ensureSemantics();
    var retries = 0;
    await tester.pumpWidget(
      _host(
        AppErrorWidget(
          title: 'Scan failed',
          message: 'Could not read the gallery.',
          retryLabel: 'Retry now',
          onRetry: () => retries++,
        ),
      ),
    );
    expect(find.text('Scan failed'), findsOneWidget);
    expect(find.text('Could not read the gallery.'), findsOneWidget);
    expect(find.bySemanticsLabel('Scan failed. Could not read the gallery.'),
        findsOneWidget);
    expect(find.text('Retry now'), findsOneWidget);

    await tester.tap(find.text('Retry now'));
    await tester.pump();
    expect(retries, 1);
    handle.dispose();
  });

  testWidgets('compact mode shows a text retry button and secondary action',
      (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      _host(
        AppErrorWidget(
          message: 'Failed',
          compact: true,
          onRetry: () => retries++,
          secondaryAction: TextButton(
            onPressed: () {},
            child: const Text('Report'),
          ),
        ),
      ),
    );
    // Compact uses the text-style retry action, not the filled button.
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byKey(const Key('appErrorRetryButton')), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    await tester.tap(find.byKey(const Key('appErrorRetryButton')));
    await tester.pump();
    expect(retries, 1);
  });

  testWidgets('collapsible details expand and copy notifies the caller',
      (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    var copied = 0;
    await tester.pumpWidget(
      _host(
        AppErrorWidget(
          message: 'Failed',
          details: 'Exception: boom',
          onDetailsCopied: () => copied++,
        ),
      ),
    );
    expect(find.byType(SelectableText), findsNothing);

    await tester.tap(find.text('Show details'));
    await tester.pumpAndSettle();
    expect(find.byType(SelectableText), findsOneWidget);

    await tester.tap(find.byKey(const Key('appErrorCopyDetails')));
    await tester.pumpAndSettle();
    expect(copied, 1);
    expect(
      calls.any((call) => call.method == 'Clipboard.setData'),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('non-collapsible details render immediately', (tester) async {
    await tester.pumpWidget(
      _host(
        const AppErrorWidget(
          message: 'Failed',
          details: 'Exception: boom',
          collapsibleDetails: false,
          allowCopyDetails: false,
        ),
      ),
    );
    expect(find.byType(SelectableText), findsOneWidget);
    expect(find.byKey(const Key('appErrorCopyDetails')), findsNothing);
  });
}
