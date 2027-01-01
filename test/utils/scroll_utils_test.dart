import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/scroll_utils.dart';

Widget _listApp(ScrollController controller) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        height: 200,
        child: ListView.builder(
          controller: controller,
          itemCount: 50,
          itemBuilder: (context, index) =>
              SizedBox(height: 40, child: Text('row $index')),
        ),
      ),
    ),
  );
}

/// Tests for scroll utilities: safe defaults for detached controllers, live
/// scroll tracking and clamped scrollTo extents.
void main() {
  test('detached controllers degrade to safe defaults', () {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    expect(ScrollUtils.isScrolledDown(controller), isFalse);
    expect(ScrollUtils.scrollProgress(controller), 0);
    expect(ScrollUtils.remainingExtent(controller), 0);
    expect(ScrollUtils.isAtBottom(controller), isFalse);
    ScrollUtils.jumpToTop(controller);
  });

  testWidgets('scroll helpers track the live position', (tester) async {
    final controller = ScrollController();
    await tester.pumpWidget(_listApp(controller));

    expect(ScrollUtils.isScrolledDown(controller), isFalse);
    expect(ScrollUtils.scrollProgress(controller), 0);
    expect(ScrollUtils.remainingExtent(controller), greaterThan(0));
    expect(ScrollUtils.isAtBottom(controller), isFalse);

    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();

    expect(ScrollUtils.isScrolledDown(controller), isTrue);
    expect(ScrollUtils.isAtBottom(controller), isTrue);
    expect(ScrollUtils.scrollProgress(controller), closeTo(1, 0.001));

    ScrollUtils.jumpToTop(controller);
    await tester.pump();
    expect(controller.offset, 0);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('scrollTo clamps to the live extent', (tester) async {
    final controller = ScrollController();
    await tester.pumpWidget(_listApp(controller));

    unawaited(ScrollUtils.scrollToBottom(controller));
    await tester.pumpAndSettle();
    expect(ScrollUtils.isAtBottom(controller), isTrue);

    unawaited(ScrollUtils.scrollTo(controller, -500));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);

    unawaited(ScrollUtils.scrollToTop(controller));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
