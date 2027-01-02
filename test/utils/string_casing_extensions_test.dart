import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/string_casing_extensions.dart';

/// Tests for [StringCasingExtensions]: capitalized/title case, snake/kebab/
/// camel/pascal conversions, smart title casing, breadcrumbs and preference
/// labels.
void main() {
  group('StringCasingExtensions', () {
    test('toCapitalized and toTitleCase', () {
      expect('hElLo'.toCapitalized(), 'Hello');
      expect(''.toCapitalized(), '');
      expect('hello   world'.toTitleCase(), 'Hello World');
      expect('  tab\tseparated\nwords '.toTitleCase(), 'Tab Separated Words');
    });

    test('toSnakeCase handles acronyms and separators', () {
      expect('HTMLParser'.toSnakeCase(), 'html_parser');
      expect('userID'.toSnakeCase(), 'user_id');
      expect('Foo2Bar'.toSnakeCase(), 'foo2_bar');
      expect('kebab-case value'.toSnakeCase(), 'kebab_case_value');
    });

    test('toKebabCase mirrors snake case', () {
      expect('userID'.toKebabCase(), 'user-id');
      expect('Hello World'.toKebabCase(), 'hello-world');
    });

    test('camel and pascal case round trip words', () {
      expect('user_name'.toCamelCase(), 'userName');
      expect('UserName'.toCamelCase(), 'userName');
      expect('USER_ID'.toCamelCase(), 'userId');
      expect('http server'.toPascalCase(), 'HttpServer');
    });

    test('single line and first words', () {
      expect(' a\n b\t c '.singleLine, 'a b c');
      expect('a b c d'.firstWords(2), 'a b');
      expect('a b'.firstWords(5), 'a b');
      expect('a b'.firstWords(0), '');
    });

    test('smart title case keeps small words lower after the first', () {
      expect(
        'the lord of the rings'.toSmartTitleCase(),
        'The Lord of the Rings',
      );
      expect('a tale of two cities'.toSmartTitleCase(), 'A Tale of Two Cities');
    });

    test('breadcrumb drops blank segments', () {
      expect('Groceries ·  · BigBasket'.toBreadcrumb(), 'Groceries · BigBasket');
      expect('  '.toBreadcrumb(), '');
    });

    test('breadcrumb keeps the full custom separator when splitting', () {
      expect(
        'Groceries - Big-Basket - Mar 3'.toBreadcrumb(' - '),
        'Groceries - Big-Basket - Mar 3',
      );
      expect('A   B\tC'.toBreadcrumb(' '), 'A B C');
    });

    test('preference labels split camel case', () {
      expect('ocrOnWifiOnly'.preferenceLabel, 'Ocr on wifi only');
      expect('ocrOnWifiOnly'.preferenceTitle, 'Ocr On Wifi Only');
    });
  });
}
