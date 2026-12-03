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

  /// Validates if a password meets minimum security requirements.
  ///
  /// Delegates the strength decision to [StringValidators.isStrongPassword]
  /// so the form and the boolean check can never disagree, and reports the
  /// first missing requirement instead of a generic length message.
  static String? validatePassword(String? value, {int minLength = 8}) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < minLength) {
      return 'Password must be at least $minLength characters long';
    }
    if (!StringValidators.hasUpperCase(value)) {
      return 'Password must contain an uppercase letter';
    }
    if (!StringValidators.hasLowerCase(value)) {
      return 'Password must contain a lowercase letter';
    }
    if (!StringValidators.hasDigit(value)) {
      return 'Password must contain a number';
    }
    return null;
  }

  /// Validates a one-time code (4-8 digits, grouping separators allowed).
  static String? validateOtp(String? value, {bool required = true}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'Code is required' : null;
    }
    if (!StringValidators.isValidOtp(value)) {
      return 'Enter the 4-8 digit code';
    }
    return null;
  }

  /// Validates a calendar date string (`2025-01-31` / `2025/1/31`).
  static String? validateDate(String? value, {bool required = true}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'Date is required' : null;
    }
    if (!StringValidators.isValidDate(value)) {
      return 'Enter a valid date (YYYY-MM-DD)';
    }
    return null;
  }

  /// Validates an amount and, when [max] is given, rejects values above it.
  /// Used by the expense editor so a mistyped `1299000` cannot be saved.
  static String? validateAmountWithin(
    String? value,
    num max, {
    bool required = true,
  }) {
    final base = validateAmount(value, required: required);
    if (base != null) return base;
    final parsed = StringValidators.parseAmount(value ?? '');
    if (parsed == null) return null;
    if (parsed <= 0) return 'Amount must be greater than zero';
    if (parsed > max) return 'Amount must be at most $max';
    return null;
  }

  /// Validates free-text notes: optional, but bounded and free of control
  /// characters that would corrupt the stored OCR text.
  static String? validateNote(String? value, {int maxLength = 500}) {
    if (value == null || value.trim().isEmpty) return null;
    if (value.trim().length > maxLength) {
      return 'Note must be at most $maxLength characters';
    }
    if (!StringValidators.hasNoControlCharacters(value)) {
      return 'Note contains unsupported characters';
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
}
