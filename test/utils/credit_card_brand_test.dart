import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_credit_card_input.dart';

/// Tests for credit-card brand detection in [SbCreditCardInput]: Visa,
/// Mastercard IINs, Amex, Discover, separator/letter skipping and unknown
/// inputs.
void main() {
  group('SbCreditCardInput.detectBrand', () {
    test('identifies Visa from a leading 4', () {
      expect(SbCreditCardInput.detectBrand('4111 1111'), 'Visa');
      expect(SbCreditCardInput.detectBrand('40'), 'Visa');
    });

    test('identifies Mastercard 51-55 and 22xx IINs', () {
      expect(SbCreditCardInput.detectBrand('51'), 'Mastercard');
      expect(SbCreditCardInput.detectBrand('55'), 'Mastercard');
      expect(SbCreditCardInput.detectBrand('2221'), 'Mastercard');
      // 50 falls outside the 51-55 range.
      expect(SbCreditCardInput.detectBrand('50'), isNull);
    });

    test('identifies Amex 34/37', () {
      expect(SbCreditCardInput.detectBrand('34'), 'Amex');
      expect(SbCreditCardInput.detectBrand('3712'), 'Amex');
    });

    test('identifies Discover 6011 and 65', () {
      expect(SbCreditCardInput.detectBrand('6011'), 'Discover');
      expect(SbCreditCardInput.detectBrand('65'), 'Discover');
    });

    test('ignores separators and letters when scanning digits', () {
      expect(SbCreditCardInput.detectBrand('  4111-1111 '), 'Visa');
    });

    test('returns null for too-short or unknown input', () {
      expect(SbCreditCardInput.detectBrand(''), isNull);
      expect(SbCreditCardInput.detectBrand('9'), isNull);
      expect(SbCreditCardInput.detectBrand('91'), isNull);
    });
  });
}
