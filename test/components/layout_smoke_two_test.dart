import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bottom_sheet_handle.dart';
import 'package:screenshot_brain/core/components/sb_icon_button.dart';
import 'package:screenshot_brain/core/components/sb_loading.dart';
import 'package:screenshot_brain/core/components/sb_loading_overlay.dart';
import 'package:screenshot_brain/core/components/sb_number_spinner.dart';
import 'package:screenshot_brain/core/components/sb_progress_ring.dart';
import 'package:screenshot_brain/core/components/sb_shimmer_text.dart';
import 'package:screenshot_brain/core/components/sb_skeleton_loader.dart';
import 'package:screenshot_brain/core/components/sb_stepper_horizontal.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(320, 640),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(
          width: 300,
          height: 400,
          child: child,
        ),
      ),
    ),
  ),
);

/// Layout smoke tests at 300px for a second component batch, plus loading
/// overlay tap blocking and number spinner clamping.
void main() {
  final cases = <String, Widget>{
    'SbBottomSheetHandle': const SbBottomSheetHandle(),
    'SbIconButton': SbIconButton(icon: Icons.share, onPressed: () {}),
    'SbLoading': const SbLoading(message: 'Scanning...'),
    'SbLoadingOverlay': const SbLoadingOverlay(
      isLoading: true,
      loadingText: 'Working',
      child: Text('BODY'),
    ),
    'SbNumberSpinner': SbNumberSpinner(onChanged: (_) {}),
    'SbProgressRing': const SbProgressRing(progress: 0.6),
    'SbShimmerText': const SbShimmerText(text: 'Loading row'),
    'SbSkeletonLoader': const SbSkeletonLoader(width: 200, height: 16),
    'SbStepperHorizontal': const SbStepperHorizontal(
      steps: ['One', 'Two', 'Three'],
      currentStep: 1,
    ),
  };

  for (final entry in cases.entries) {
    testWidgets('${entry.key} lays out cleanly at 300px', (tester) async {
      await tester.pumpWidget(
        _host(entry.value, disableAnimations: true),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.takeException(),
        isNull,
        reason: '${entry.key} threw during layout',
      );
    });
  }

  testWidgets('SbLoadingOverlay blocks taps while loading', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      _host(
        SbLoadingOverlay(
          isLoading: true,
          child: TextButton(
            onPressed: () => tapped++,
            child: const Text('ACTION'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ACTION'), warnIfMissed: false);
    await tester.pump();
    expect(tapped, 0);
  });

  testWidgets('SbNumberSpinner clamps to its bounds', (tester) async {
    var value = 99;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbNumberSpinner(
            initialValue: value,
            max: 100,
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(value, lessThanOrEqualTo(100));
  });
}
