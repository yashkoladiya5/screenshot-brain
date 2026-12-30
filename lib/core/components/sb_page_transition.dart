import 'package:flutter/material.dart';

/// Route transition effect applied between the previous route and [child].
enum SbTransitionType {
  /// Fade the incoming route in.
  fade,

  /// Slide the route in from the left edge.
  slideRight,

  /// Slide the route in from the right edge.
  slideLeft,

  /// Slide the route in from the bottom edge.
  slideUp,

  /// Slide the route in from the top edge.
  slideDown,

  /// Scale the route up from zero.
  scale,

  /// Grow the route's box from zero height.
  size,
}

/// A [PageRouteBuilder] route that enters (and reverses) [child] with the
/// chosen [SbTransitionType] over [duration] (default 300 ms) using [curve]
/// (default ease-in-out).
///
/// The transition is decorative, so under reduced motion the destination
/// route appears instantly with no slide or scale. [scale] and [size]
/// respect [alignment] (default centered); the slide directions are fixed.
class SbPageTransition<T> extends PageRouteBuilder<T> {
  /// The route's page content.
  final Widget child;

  /// Transition effect; defaults to a fade.
  final SbTransitionType type;

  /// Length of the transition in both directions; defaults to 300 ms.
  final Duration duration;

  /// Easing curve applied to the transition; defaults to ease-in-out.
  final Curve curve;

  /// Alignment used by [SbTransitionType.scale] and [SbTransitionType.size];
  /// defaults to centered.
  final Alignment? alignment;

  SbPageTransition({
    required this.child,
    this.type = SbTransitionType.fade,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeInOut,
    this.alignment,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => child,
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            // Route animations are decorative: motion-reduced settings get
            // the destination immediately instead of a slide/scale.
            if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
              return child;
            }
            switch (type) {
              case SbTransitionType.fade:
                return FadeTransition(
                  opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
                    CurvedAnimation(parent: animation, curve: curve),
                  ),
                  child: child,
                );
              case SbTransitionType.scale:
                return ScaleTransition(
                  scale: Tween<double>(begin: 0.0, end: 1.0).animate(
                    CurvedAnimation(parent: animation, curve: curve),
                  ),
                  alignment: alignment ?? Alignment.center,
                  child: child,
                );
              case SbTransitionType.size:
                return Align(
                  alignment: alignment ?? Alignment.center,
                  child: SizeTransition(
                    sizeFactor: Tween<double>(begin: 0.0, end: 1.0).animate(
                      CurvedAnimation(parent: animation, curve: curve),
                    ),
                    child: child,
                  ),
                );
              case SbTransitionType.slideRight:
                return SlideTransition(
                  position: Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero).animate(
                    CurvedAnimation(parent: animation, curve: curve),
                  ),
                  child: child,
                );
              case SbTransitionType.slideLeft:
                return SlideTransition(
                  position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(
                    CurvedAnimation(parent: animation, curve: curve),
                  ),
                  child: child,
                );
              case SbTransitionType.slideUp:
                return SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(
                    CurvedAnimation(parent: animation, curve: curve),
                  ),
                  child: child,
                );
              case SbTransitionType.slideDown:
                return SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero).animate(
                    CurvedAnimation(parent: animation, curve: curve),
                  ),
                  child: child,
                );
            }
          },
        );
}
