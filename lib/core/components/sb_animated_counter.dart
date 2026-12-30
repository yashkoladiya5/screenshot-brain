import 'package:flutter/material.dart';

/// A number that animates from 0 up to [value] over [duration] with an
/// ease-out curve, wrapped in optional [prefix] and [suffix] text.
///
/// [formatter] customises how each intermediate integer is rendered (e.g.
/// grouped thousands). Under reduced motion the final value appears
/// instantly. The per-frame digits are excluded from the semantics tree; the
/// whole counter is announced once as "prefix + formatted value + suffix"
/// (or [semanticLabel] when given).
class SbAnimatedCounter extends StatelessWidget {
  /// The number to count up to.
  final int value;

  /// Text style for the digits; defaults to bold headline medium.
  final TextStyle? style;

  /// Length of the count-up; defaults to 500 ms.
  final Duration duration;

  /// Optional formatter applied to the animated integer, e.g. grouped
  /// thousands (`(v) => v.grouped()`).
  final String Function(int value)? formatter;

  /// Text prepended to the number (e.g. a currency symbol).
  final String prefix;

  /// Text appended to the number (e.g. `%` or ` shots`).
  final String suffix;

  /// Accessibility label; defaults to the formatted final value. The
  /// per-frame digits are excluded from the semantics tree so a screen
  /// reader announces the number once, not on every animation tick.
  final String? semanticLabel;

  const SbAnimatedCounter({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 500),
    this.formatter,
    this.prefix = '',
    this.suffix = '',
    this.semanticLabel,
  });

  String _format(int number) => formatter?.call(number) ?? '$number';

  @override
  Widget build(BuildContext context) {
    final effectiveStyle =
        style ??
        Theme.of(
          context,
        ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: semanticLabel ?? '$prefix${_format(value)}$suffix',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: value.toDouble()),
        duration: reduceMotion ? Duration.zero : duration,
        curve: Curves.easeOutCubic,
        builder: (context, val, child) {
          return Text(
            '$prefix${_format(val.toInt())}$suffix',
            style: effectiveStyle,
          );
        },
      ),
    );
  }
}
