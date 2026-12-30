import 'package:flutter/material.dart';

/// A pull-to-refresh wrapper around a [RefreshIndicator]: dragging the
/// scrollable [child] down runs [onRefresh] once the drag passes
/// [edgeOffset], with the indicator settling at [displacement] from the top.
///
/// Colors default to the theme's primary and surface. [enabled] false swaps
/// the callback for a no-op and silences the gesture hint, keeping the
/// wrapper (and the list's scroll position) in the tree while a previous
/// refresh runs. [notificationPredicate] can target a specific scrollable
/// instead of the nearest descendant, and [semanticsLabel] names the gesture
/// for screen readers (default "Pull down to refresh"). A non-finite or
/// negative [displacement]/[edgeOffset] falls back to 40/0.
class SbPullToRefresh extends StatelessWidget {
  /// The scrollable content that gets pulled.
  final Widget child;

  /// The refresh task; runs once the drag passes the threshold.
  final Future<void> Function() onRefresh;

  /// Disables the gesture without removing the wrapper from the tree, so a
  /// screen can keep its scroll position while a previous refresh is running.
  final bool enabled;

  /// Optional brand overrides; both default to the surrounding color scheme.
  final Color? color;
  final Color? backgroundColor;

  /// Distance the indicator travels before it settles at the top edge.
  final double displacement;

  /// How far the user must drag before the refresh triggers.
  final double edgeOffset;

  /// Which scrollable's notifications drive the indicator. Defaults to the
  /// nearest descendant, which is right for a single-list screen.
  final ScrollNotificationPredicate? notificationPredicate;

  /// Accessibility announcement while a refresh is in flight.
  final String? semanticsLabel;

  const SbPullToRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
    this.enabled = true,
    this.color,
    this.backgroundColor,
    this.displacement = 40.0,
    this.edgeOffset = 0.0,
    this.notificationPredicate,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final safeDisplacement = displacement.isFinite && displacement >= 0
        ? displacement
        : 40.0;
    final safeEdgeOffset = edgeOffset.isFinite && edgeOffset >= 0
        ? edgeOffset
        : 0.0;

    return Semantics(
      // Disabled wrappers should not invite a gesture that does nothing.
      label: enabled ? (semanticsLabel ?? 'Pull down to refresh') : null,
      child: RefreshIndicator(
        color: color ?? colorScheme.primary,
        backgroundColor: backgroundColor ?? colorScheme.surface,
        strokeWidth: 2.5,
        displacement: safeDisplacement,
        edgeOffset: safeEdgeOffset,
        notificationPredicate:
            notificationPredicate ?? defaultScrollNotificationPredicate,
        // RefreshIndicator has no `enabled` flag; swapping the callback for a
        // no-op keeps the scrollable's physics untouched while the gesture is
        // disabled, and the zero-duration future never leaves the spinner up.
        onRefresh: enabled ? onRefresh : () async {},
        child: child,
      ),
    );
  }
}
