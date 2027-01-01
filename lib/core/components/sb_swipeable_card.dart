import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A styled [Dismissible] card: swiping reveals a rounded [background] (and
/// an optional [secondaryBackground] on the opposite side) and calls
/// [onDismissed] once the card is swiped away.
///
/// Without a [secondaryBackground] the default swipe direction is
/// start-to-end (revealing [background] behind the card); supplying one
/// switches the default to horizontal with each background on its side.
/// Both backgrounds are clipped to [SBRadius.lg] rounded corners. Known
/// limitations: the Dismissible removes the card after dismissal, so host
/// lists must drop the item from their data in [onDismissed]; and a
/// non-empty [semanticsLabel] is attached as a hint (swipe instructions) so
/// the card content stays the accessibility label.
class SbSwipeableCard extends StatelessWidget {
  /// The card's foreground content.
  final Widget child;

  /// Widget revealed behind the card while swiping start to end (or only
  /// side when no [secondaryBackground] is given).
  final Widget background;

  /// Widget revealed on the other side when the card can be swiped
  /// horizontally; null restricts swipes to start-to-end only.
  final Widget? secondaryBackground;

  /// Called after the card is dismissed (passes through the swipe
  /// direction's standard callback).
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
