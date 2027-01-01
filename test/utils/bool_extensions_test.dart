import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/bool_extensions.dart';

/// Tests for [BoolExtensions] and nullable bool helpers: conversions,
/// folding, conditionals, implication and setting helpers.
void main() {
  group('BoolExtensions', () {
    test('toInt, toYesNo and toOnOff map both values', () {
      expect(true.toInt(), 1);
      expect(false.toInt(), 0);
      expect(true.toYesNo(), 'Yes');
      expect(false.toYesNo(), 'No');
      expect(true.toOnOff(), 'On');
      expect(false.toOnOff(), 'Off');
    });

    test('fold, toggle and flipIf', () {
      expect(true.fold('a', 'b'), 'a');
      expect(false.fold('a', 'b'), 'b');
      expect(true.toggle(), isFalse);
      expect(false.toggle(), isTrue);
      expect(true.flipIf(true), isFalse);
      expect(true.flipIf(false), isTrue);
    });

    test('thenV returns values and throws on a missing fallback', () {
      expect(true.thenV(5), 5);
      expect(false.thenV(5, orElse: 6), 6);
      expect(() => false.thenV(5), throwsStateError);
      expect(false.thenV<int?>(5, orElse: null), isNull);
    });

    test('whenTrue, whenFalse, select, implies, and/or', () {
      expect(true.whenTrue('x'), 'x');
      expect(false.whenTrue('x'), isNull);
      expect(false.whenFalse('x'), 'x');
      expect(true.whenFalse('x'), isNull);
      expect(false.select('x', fallback: 'y'), 'y');
      expect(true.select('x'), 'x');
      expect(true.implies(false), isFalse);
      expect(false.implies(false), isTrue);
      expect(true.and(true), isTrue);
      expect(false.or(true), isTrue);
    });
  });

  group('NullableBoolExtensions', () {
    test('orFalse, orTrue and or', () {
      expect(null.orFalse, isFalse);
      expect(null.orTrue, isTrue);
      expect(true.orFalse, isTrue);
      expect(null.or(false), isFalse);
    });

    test('pair and equals', () {
      expect(true.pair('on', 'off'), 'on');
      expect(false.pair('on', 'off'), 'off');
      expect(null.pair('on', 'off'), 'off');
      expect(true.equals(true), isTrue);
      expect(null.equals(false), isFalse);
    });

    test('setting helpers', () {
      expect(true.isExplicitlyOn, isTrue);
      expect(null.isExplicitlyOn, isFalse);
      expect(true.labelOr('unset'), 'On');
      expect(false.labelOr('unset'), 'Off');
      expect(null.labelOr('unset'), 'unset');
    });
  });
}
