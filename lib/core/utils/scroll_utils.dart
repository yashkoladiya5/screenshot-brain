import 'package:flutter/material.dart';

class ScrollUtils {
  /// Scrolls the provided [ScrollController] to the very top.
  /// Iterates all attached positions (same rationale as [scrollToBottom]):
  /// `controller.animateTo` routes through `controller.position`, which
  /// throws StateError when one controller drives more than one scroll view
  /// (tabbed panes, split views), so a "back to top" gesture crashed there.
  static Future<void> scrollToTop(
    ScrollController controller, {
    Duration duration = const Duration(milliseconds: 300),
  }) async {
    if (!controller.hasClients) return;
    await Future.wait<void>(<Future<void>>[
      for (final ScrollPosition position in List<ScrollPosition>.of(
        controller.positions,
      ))
        position.animateTo(0, duration: duration, curve: Curves.easeOut),
    ]);
  }

  /// Scrolls the provided [ScrollController] to the very bottom.
  static Future<void> scrollToBottom(
    ScrollController controller, {
    Duration duration = const Duration(milliseconds: 300),
  }) async {
    if (!controller.hasClients) return;
    // Iterate all attached positions: a single controller can drive more
    // than one scroll view, and `controller.position` throws in that case.
    // Each view animates to its own maximum extent.
    await Future.wait<void>(<Future<void>>[
      for (final ScrollPosition position in List<ScrollPosition>.of(
        controller.positions,
      ))
        position.animateTo(
          position.maxScrollExtent,
          duration: duration,
          curve: Curves.easeOut,
        ),
    ]);
  }

  /// Jumps (without animation) to the very top of every attached position.
  ///
  /// Used when a list is rebuilt and an animated scroll would fight the new
  /// layout, e.g. after switching filter tabs.
  static void jumpToTop(ScrollController controller) {
    if (!controller.hasClients) return;
    for (final ScrollPosition position in List<ScrollPosition>.of(
      controller.positions,
    )) {
      position.jumpTo(0);
    }
  }

  /// True when any attached position is scrolled away from the top by more
  /// than [threshold] pixels. Drives "show back-to-top button" affordances
  /// without rebuilding on every scroll offset change.
  static bool isScrolledDown(
    ScrollController controller, {
    double threshold = 24,
  }) {
    if (!controller.hasClients) return false;
    for (final ScrollPosition position in List<ScrollPosition>.of(
      controller.positions,
    )) {
      if (position.hasContentDimensions && position.pixels > threshold) {
        return true;
      }
    }
    return false;
  }

  /// Fraction (0..1) of the content already scrolled, or 0 when the content
  /// fits the viewport. Safe to call before the first layout.
  static double scrollProgress(ScrollController controller) {
    if (!controller.hasClients) return 0;
    final position = controller.positions.isEmpty
        ? null
        : controller.positions.first;
    if (position == null || !position.hasContentDimensions) return 0;
    final max = position.maxScrollExtent;
    if (max <= 0) return 0;
    return (position.pixels / max).clamp(0.0, 1.0);
  }

  /// Removes the glowing scroll behavior on Android when at the edge.
  static Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return StretchingOverscrollIndicator(
      axisDirection: details.direction,
      child: child,
    );
  }
}
