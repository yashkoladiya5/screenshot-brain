import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/color_extensions.dart';

/// Tests for the [ColorExtensions] helpers: hex formatting, transparency and
/// clamped opacity, lighten/darken luminance direction, contrast and
/// readable ink, compositing, mixing, state lifts, soft fills and status
/// pairs.
void main() {
  const cyan = Color(0xFF00E5FF);

  test('hex formatting keeps channels in order', () {
    expect(cyan.hex, '#00E5FF');
    expect(cyan.hexWithAlpha, '#FF00E5FF');
    expect(const Color(0x80000000).hexWithAlpha, '#80000000');
  });

  test('transparency and opacity helpers clamp safely', () {
    expect(Colors.transparent.isTransparent, isTrue);
    expect(Colors.transparent.isOpaque, isFalse);
    expect(Colors.black.isOpaque, isTrue);
    expect(cyan.withSafeOpacity(2).a, 1.0);
    expect(cyan.withSafeOpacity(-1).a, 0.0);
    expect(cyan.withAlphaValue(0.5).a, 0.5);
  });

  test('darken lowers and lighten raises relative luminance', () {
    final darker = cyan.darken(0.2);
    final lighter = cyan.lighten(0.2);
    expect(darker.luminanceRatio, lessThan(cyan.luminanceRatio));
    expect(lighter.luminanceRatio, greaterThan(cyan.luminanceRatio));
  });

  test('contrast and readable ink stay on the readable side', () {
    expect(Colors.black.contrastWith(Colors.white), closeTo(21, 0.5));
    expect(Colors.white.isReadableOn(Colors.black), isTrue);
    expect(Colors.black.isReadableOn(Colors.white), isTrue);
    expect(Colors.black.readableInk, Colors.white);
    expect(Colors.white.readableInk, Colors.black);
  });

  test('mix, over and state lift stay between their endpoints', () {
    final half = Colors.black.mixWith(Colors.white, 0.5);
    expect(half.r, greaterThan(0));
    expect(half.r, lessThan(1));
    expect(Colors.transparent.over(Colors.red), Colors.red);
    expect(Colors.white.stateLift(dark: true).computeLuminance(), greaterThanOrEqualTo(Colors.white.computeLuminance()));
    expect(Colors.white.stateLift(dark: false).computeLuminance(), lessThan(Colors.white.computeLuminance()));
  });

  test('derived surfaces keep alpha where expected', () {
    expect(cyan.hairlineBorder.a, closeTo(0.24, 0.001));
    expect(cyan.softFill.a, closeTo(0.14, 0.001));
    expect(cyan.gradientEnd.luminanceRatio, lessThan(cyan.luminanceRatio));
    expect(cyan.muted.luminanceRatio, isNot(equals(cyan.luminanceRatio)));
    final pair = cyan.statusPairOn(Colors.white);
    expect(pair.$1.a, 1.0);
    expect(pair.$2 == Colors.black || pair.$2 == Colors.white, isTrue);
  });
}
