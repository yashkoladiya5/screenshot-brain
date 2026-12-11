import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbSwipeableCard extends StatelessWidget {
  final Widget child;
  final Widget background;
  final Widget? secondaryBackground;
  final VoidCallback onDismissed;

  /// Key handed to the underlying [Dismissible]. Pass the row id when the
  /// card lives in a list: the previous internal `UniqueKey()` was recreated
  /// on every rebuild, which reset an in-flight swipe and lost the row's
  /// dismissible state. Falls back to [key] and then to the child's identity.
  final Key? dismissibleKey;

  /// Swipe direction; defaults to horizontal when [secondaryBackground] is
  /// supplied and end-to-start (the usual "delete") otherwise.
  final DismissDirection? direction;

  /// Optional guard run before dismissing, e.g. a confirmation dialog.
  final ConfirmDismissCallback? confirmDismiss;

  /// Per-direction thresholds; defaults to Flutter's 0.4 of the card width.
  final Map<DismissDirection, double>? dismissThresholds;

  /// How long the removed card takes to collapse; null keeps the default.
  final Duration? resizeDuration;

  /// Drag start behaviour for cards that sit inside a horizontally scrolling
  /// list; defaults to [HitTestBehavior.opaque].
  final HitTestBehavior behavior;

  /// Accessibility label for the swipe action, e.g. "Swipe to archive".
  final String? semanticsLabel;

  const SbSwipeableCard({
    super.key,
    required this.child,
    required this.background,
    required this.onDismissed,
    this.secondaryBackground,
    this.dismissibleKey,
    this.direction,
    this.confirmDismiss,
    this.dismissThresholds,
    this.resizeDuration,
    this.behavior = HitTestBehavior.opaque,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveDirection =
        direction ??
        (secondaryBackground == null
            ? DismissDirection.startToEnd
            : DismissDirection.horizontal);

    Widget rounded(Widget content) => Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SBRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );

    final dismissible = Dismissible(
      key: dismissibleKey ?? key ?? ObjectKey(child),
      direction: effectiveDirection,
      onDismissed: (direction) => onDismissed(),
      confirmDismiss: confirmDismiss,
      dismissThresholds:
          dismissThresholds ?? const <DismissDirection, double>{},
      resizeDuration: resizeDuration,
      behavior: behavior,
      background: rounded(background),
      secondaryBackground: secondaryBackground == null
          ? null
          : rounded(secondaryBackground!),
      child: child,
    );

    final label = semanticsLabel?.trim();
    if (label == null || label.isEmpty) return dismissible;
    // Swipe instructions belong in the hint: keeping the card content as the
    // label would hide what the row actually is.
    return Semantics(container: true, hint: label, child: dismissible);
  }
}
