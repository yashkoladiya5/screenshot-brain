import 'string_validators.dart';

/// Form-field validators: thin wrappers that turn the boolean checks in
/// [StringValidators] into `String?` error messages suitable for
/// `TextFormField.validator`. Error message semantics match the historical
/// behavior ('X is required' / 'Enter a valid ...').
class ValidatorUtils {
  ValidatorUtils._();

  /// Validates if an email is formatted correctly.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    if (!StringValidators.isValidEmail(value)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Validates if a required field is filled.
  static String? validateRequired(
    String? value, [
    String fieldName = 'This field',
  ]) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Required + maximum length in one validator (e.g. merchant notes).
  static String? validateRequiredWithMaxLength(
    String? value,
    int maxLength, {
    String fieldName = 'This field',
  }) {
    final required = validateRequired(value, fieldName);
    if (required != null) return required;
    if (value!.trim().length > maxLength) {
      return '$fieldName must be at most $maxLength characters';
    }
    return null;
  }

  /// Validates a phone number (E.164 with a 10-digit national fallback).
  static String? validatePhone(String? value, {bool required = true}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'Phone number is required' : null;
    }
    if (!StringValidators.isValidPhone(value)) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  /// Validates a URL (http/https, scheme optional).
  static String? validateUrl(String? value, {bool required = true}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'URL is required' : null;
    }
    if (!StringValidators.isValidUrl(value)) {
      return 'Enter a valid URL';
    }
    return null;
  }

  /// Validates an amount string in any currency format the app extracts
  /// (₹1,29,900 / $1,299.90 / 1.299,90 / 1299).
  static String? validateAmount(String? value, {bool required = true}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'Amount is required' : null;
    }
    if (!StringValidators.isValidAmount(value)) {
      return 'Enter a valid amount';
    }
    return null;
  }

  /// Validates an amount and rejects values outside [min]..[max].
  ///
  /// The range check runs on the parsed number, not the string, so
  /// `₹1,29,900` is compared as 129900. A zero or negative amount is
  /// rejected unless [allowZero] is set — an expense of 0 is almost always
  /// an OCR miss rather than a real entry.
  static String? validateAmountInRange(
    String? value, {
    double min = 0,
    double max = 100000000,
    bool allowZero = false,
    bool required = true,
  }) {
    final base = validateAmount(value, required: required);
    if (base != null) return base;
    if (value == null || value.trim().isEmpty) return null;
    final parsed = StringValidators.parseAmount(value);
    if (parsed == null) return 'Enter a valid amount';
    if (!allowZero && parsed <= 0) return 'Amount must be greater than zero';
    if (parsed < min) {
      return 'Amount must be at least ${min.toStringAsFixed(0)}';
    }
    if (parsed > max) return 'Amount must be at most ${max.toStringAsFixed(0)}';
    return null;
  }

}

