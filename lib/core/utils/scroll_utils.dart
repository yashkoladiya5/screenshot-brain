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

  /// Scrolls every attached position to [offset], clamped to that
  /// position's own extent so a shared controller with differently sized
  /// children never overshoots.
  static Future<void> scrollTo(
    ScrollController controller,
    double offset, {
    Duration duration = const Duration(milliseconds: 300),
  }) async {
    if (!controller.hasClients) return;
    await Future.wait<void>(<Future<void>>[
      for (final ScrollPosition position in List<ScrollPosition>.of(
        controller.positions,
      ))
        position.animateTo(
          offset.clamp(position.minScrollExtent, position.maxScrollExtent),
          duration: duration,
          curve: Curves.easeOut,
        ),
    ]);
  }

  /// True when the content is scrolled to (or within [tolerance] of) the
  /// bottom. Drives "load more" triggers without a listener per frame.
  static bool isAtBottom(
    ScrollController controller, {
    double tolerance = 32,
  }) {
    if (!controller.hasClients) return false;
    for (final ScrollPosition position in List<ScrollPosition>.of(
      controller.positions,
    )) {
      if (!position.hasContentDimensions) continue;
      if (position.maxScrollExtent - position.pixels <= tolerance) {
        return true;
      }
    }
    return false;
  }

  /// Remaining scrollable distance in pixels (0 when the content fits).
  static double remainingExtent(ScrollController controller) {
    if (!controller.hasClients) return 0;
    final position = controller.positions.isEmpty
        ? null
        : controller.positions.first;
    if (position == null || !position.hasContentDimensions) return 0;
    final remaining = position.maxScrollExtent - position.pixels;
    return remaining < 0 ? 0 : remaining;
  }

  /// A [ScrollController] listener that fires [onNearEnd] once per approach
  /// to the bottom, so pagination cannot be triggered twice for the same
  /// page while a request is in flight.
  ///
  /// Returns the listener so callers can remove it in `dispose`.
  static VoidCallback nearEndListener(
    ScrollController controller, {
    required VoidCallback onNearEnd,
    double threshold = 240,
  }) {
    var fired = false;
    return () {
      if (!controller.hasClients) return;
      final position = controller.positions.first;
      if (!position.hasContentDimensions) return;
      final nearEnd =
          position.maxScrollExtent - position.pixels <= threshold;
      if (nearEnd && !fired) {
        fired = true;
        onNearEnd();
      } else if (!nearEnd) {
        fired = false;
      }
    };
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
