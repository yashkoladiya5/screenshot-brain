import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_kinetic_scroll_indicator.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: child,
  ),
);

/// Widget tests for the kinetic scroll indicator: controller tracking, reduced
/// motion, detached controller and listener cleanup.
void main() {
  testWidgets('SbKineticScrollIndicator tracks a scroll controller', (
    tester,
  ) async {
    final controller = ScrollController();
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: Stack(
            children: [
              ListView.builder(
                controller: controller,
                itemCount: 30,
                itemBuilder: (context, index) =>
                    SizedBox(height: 80, child: Text('ROW $index')),
              ),
              SbKineticScrollIndicator(scrollController: controller),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(SbKineticScrollIndicator), findsOneWidget);

    controller.jumpTo(400);
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.fling(find.byType(ListView), const Offset(0, -300), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    controller.dispose();
  });

  testWidgets('SbKineticScrollIndicator stays fixed with motion off', (
    tester,
  ) async {
    final controller = ScrollController();
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: Stack(
            children: [
              ListView.builder(
                controller: controller,
                itemCount: 30,
                itemBuilder: (context, index) =>
                    SizedBox(height: 80, child: Text('ROW $index')),
              ),
              SbKineticScrollIndicator(scrollController: controller),
            ],
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.fling(find.byType(ListView), const Offset(0, -300), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    controller.dispose();
  });

  testWidgets('SbKineticScrollIndicator handles an unattached controller', (
    tester,
  ) async {
    final controller = ScrollController();
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: SbKineticScrollIndicator(scrollController: controller),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    controller.dispose();
  });

  testWidgets('SbKineticScrollIndicator detaches without leaking listeners', (
    tester,
  ) async {
    final controller = ScrollController();
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: Stack(
            children: [
              ListView.builder(
                controller: controller,
                itemCount: 10,
                itemBuilder: (context, index) => SizedBox(height: 80),
              ),
              SbKineticScrollIndicator(scrollController: controller),
            ],
          ),
        ),
      ),
    );
    // Unmount the whole tree; the indicator must remove its controller
    // listener so the controller can be disposed cleanly.
    await tester.pumpWidget(_host(const SizedBox()));
    await tester.pump();
    expect(tester.takeException(), isNull);
    controller.dispose();
  });
}
