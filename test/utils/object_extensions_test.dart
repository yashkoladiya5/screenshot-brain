import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/object_extensions.dart';

/// Tests for object extensions: let/also/takeIf/takeUnless, nullable
/// helpers, mapOr/onNull/asOrNull and membership/first-non-null utilities.
void main() {
  test('let, also, takeIf and takeUnless', () {
    expect(5.let((value) => value * 2), 10);
    var seen = 0;
    final returned = 'x'.also((value) => seen = value.length);
    expect(seen, 1);
    expect(returned, 'x');
    expect(5.takeIf((value) => value.isOdd), 5);
    expect(5.takeIf((value) => value.isEven), isNull);
    expect(5.takeUnless((value) => value.isEven), 5);
    expect(5.takeUnless((value) => value.isOdd), isNull);
  });

  test('nullable let, orElse and predicates', () {
    String? name;
    expect(name.letIfNotNull((value) => value.length), isNull);
    expect('abc'.letIfNotNull((value) => value.length), 3);
    expect(name.orElse('Unknown'), 'Unknown');
    expect(name.isNull, isTrue);
    expect('abc'.isNull, isFalse);
    expect('abc'.isNotNull, isTrue);
  });

  test('mapOr, onNull and asOrNull', () {
    String? name;
    expect(name.mapOr((value) => value.length, 0), 0);
    expect('abc'.mapOr((value) => value.length, 0), 3);

    var nullCalls = 0;
    name.onNull(() => nullCalls++);
    'abc'.onNull(() => nullCalls++);
    expect(nullCalls, 1);

    expect(42.asOrNull<int>(), 42);
    expect(42.asOrNull<String>(), isNull);
  });

  test('isIn and firstNonNull', () {
    expect(3.isIn([1, 2, 3]), isTrue);
    expect(4.isIn([1, 2, 3]), isFalse);
    int? a;
    int? b;
    expect(a.firstNonNull(b, 7), 7);
    expect(1.firstNonNull(b, 7), 1);
    expect(a.firstNonNull(b), isNull);
  });
}
