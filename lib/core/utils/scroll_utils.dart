import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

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
    if (!controller.hasClients || !offset.isFinite) return;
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
  static bool isAtBottom(ScrollController controller, {double tolerance = 32}) {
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
      if (!controller.hasClients || controller.positions.isEmpty) return;
      // Inspect every attached position like the rest of this class; using
      // `positions.first` missed the end of a second pane driven by the same
      // controller and could throw when that first position was detached.
      var nearEnd = false;
      for (final position in List<ScrollPosition>.of(controller.positions)) {
        if (!position.hasContentDimensions) continue;
        if (position.maxScrollExtent - position.pixels <= threshold) {
          nearEnd = true;
          break;
        }
      }
      if (nearEnd && !fired) {
        fired = true;
        onNearEnd();
      } else if (!nearEnd) {
        fired = false;
      }
    };
  }

  /// The direction the shared controller is currently scrolling, or
  /// [ScrollDirection.idle] before the first user gesture. Screens hide
  /// chrome (toolbars, FABs) on downward scroll using this.
  static ScrollDirection directionOf(ScrollController controller) {
    if (!controller.hasClients) return ScrollDirection.idle;
    for (final position in controller.positions) {
      if (!position.hasContentDimensions) continue;
      final user = position.userScrollDirection;
      if (user == ScrollDirection.reverse) return ScrollDirection.reverse;
      if (user == ScrollDirection.forward) return ScrollDirection.forward;
    }
    return ScrollDirection.idle;
  }

  /// Scrolls so that the child at [index] sits near the top of the viewport,
  /// assuming a uniform [itemExtent] (true for the library list rows). For
  /// variable-height children prefer `Scrollable.ensureVisible` on a key.
  static Future<void> scrollToIndex(
    ScrollController controller,
    int index, {
    double itemExtent = 72,
    Duration duration = const Duration(milliseconds: 300),
  }) async {
    if (index < 0) return;
    await scrollTo(controller, index * itemExtent, duration: duration);
  }

  /// True when the controller has been scrolled past a collapsed-header
  /// threshold, so an app bar can swap to its compact title.
  static bool isPastThreshold(ScrollController controller, double threshold) {
    if (!controller.hasClients) return false;
    for (final position in controller.positions) {
      if (!position.hasContentDimensions) continue;
      if (position.pixels > threshold) return true;
    }
    return false;
  }

  /// A [SliverGridDelegate] that keeps tile width inside [minTile]..[maxTile]
  /// by choosing the column count for [width], so grids stop stretching on
  /// tablets and stop crushing tiles on phones.
  static SliverGridDelegateWithMaxCrossAxisExtent gridDelegateFor(
    double width, {
    double minTile = 140,
    double maxTile = 220,
    double aspectRatio = 1,
    double spacing = 12,
  }) {
    // Guard the geometry math: NaN/Infinity (from an unbounded or pre-layout
    // width) makes `floor()` throw, and a non-positive aspect ratio asserts
    // inside the delegate. Degrade to a single sensible tile instead.
    final safeWidth = width.isFinite && width > 0 ? width : minTile;
    final safeMin = minTile.isFinite && minTile > 0 ? minTile : 1.0;
    final safeMax = maxTile.isFinite ? maxTile : safeMin;
    final max = safeMax.clamp(safeMin, double.infinity);
    final safeSpacing = spacing.isFinite && spacing >= 0 ? spacing : 0.0;
    final columns = (safeWidth / max).floor().clamp(1, 12);
    final tile = (safeWidth - safeSpacing * (columns - 1)) / columns;
    final effective = tile < safeMin ? safeMin : tile;
    return SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: effective,
      mainAxisSpacing: safeSpacing,
      crossAxisSpacing: safeSpacing,
      childAspectRatio: aspectRatio.isFinite && aspectRatio > 0
          ? aspectRatio
          : 1.0,
    );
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

/// Extra scroll maths used by sticky headers and reading progress bars.
extension ScrollProgressMetrics on ScrollController {
  /// 0..1 progress through the scrollable range, safe before first layout.
  double get progress => ScrollUtils.scrollProgress(this);

  /// True when at least one attached position has scrolled past [threshold].
  bool scrolledPast(double threshold) =>
      ScrollUtils.isPastThreshold(this, threshold);

  /// The remaining scroll distance, in pixels, of the first attached view.
  double get remaining => ScrollUtils.remainingExtent(this);
}

/// Grid delegate convenience for the library's adaptive grid.
extension AdaptiveGridDelegate on SliverGridDelegateWithMaxCrossAxisExtent {
  /// The number of columns this delegate would lay out in [availableWidth],
  /// for callers building a parallel list that must match the grid.
  int columnCount(double availableWidth) =>
      (availableWidth / maxCrossAxisExtent).ceil().clamp(1, 1 << 20);
}
