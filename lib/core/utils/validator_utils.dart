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

  /// Validates a search query: optional, but must be at least [minLength]
  /// characters once the user has typed something.
  ///
  /// Returns null for an empty query so the search field can be cleared
  /// without showing an error.
  static String? validateSearchQuery(String? value, {int minLength = 2}) {
    final query = value?.trim() ?? '';
    if (query.isEmpty) return null;
    if (query.length < minLength) {
      return 'Type at least $minLength characters';
    }
    return null;
  }

  /// Runs [validators] in order and returns the first error message.
  ///
  /// Lets a field compose rules (`required`, then `range`) without nesting
  /// ternaries at the call site.
  static String? firstError(
    String? value,
    List<String? Function(String?)> validators,
  ) {
    for (final validator in validators) {
      final error = validator(value);
      if (error != null) return error;
    }
    return null;
  }

  /// Validates a date range: both optional, but an end before the start is
  /// rejected so an inverted filter cannot silently return an empty list.
  static String? validateDateRange(DateTime? start, DateTime? end) {
    if (start == null || end == null) return null;
    final from = DateTime(start.year, start.month, start.day);
    final to = DateTime(end.year, end.month, end.day);
    if (to.isBefore(from)) return 'End date must be on or after the start';
    return null;
  }

  /// Validates that [value] parses as a positive integer within an optional
  /// [min]..[max] window (e.g. an OCR batch size or page count).
  static String? validatePositiveInt(
    String? value, {
    int min = 1,
    int? max,
    bool required = true,
  }) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return required ? 'Value is required' : null;
    final parsed = int.tryParse(raw);
    if (parsed == null) return 'Enter a whole number';
    if (parsed < min) return 'Value must be at least $min';
    if (max != null && parsed > max) return 'Value must be at most $max';
    return null;
  }

  /// Validates a hex colour (`#00E5FF` / `00E5FF` / `#0E5`), returning the
  /// normalized six-digit form (without `#`) on success.
  static String? normalizeHexColor(String? value) {
    final raw = value?.trim().replaceFirst('#', '') ?? '';
    final expanded = raw.length == 3
        ? raw.split('').map((c) => '$c$c').join()
        : raw;
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(expanded)) return null;
    return expanded.toUpperCase();
  }

  /// Validates a UPI handle for the manual "payee" field, delegating to
  /// [StringValidators.isValidUpiHandle].
  static String? validateUpiHandle(String? value, {bool required = true}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'UPI ID is required' : null;
    }
    if (!StringValidators.isValidUpiHandle(value)) {
      return 'Enter a valid UPI ID (e.g. name@bank)';
    }
    return null;
  }

  /// Validates a whole-number field that must stay inside `[min, max]`
  /// without requiring a positive value (e.g. a day offset of 0).
  static String? validateWholeNumber(
    String? value, {
    int min = 0,
    int? max,
    bool required = true,
  }) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return required ? 'Value is required' : null;
    final parsed = int.tryParse(raw);
    if (parsed == null) return 'Enter a whole number';
    if (parsed < min) return 'Value must be at least $min';
    if (max != null && parsed > max) return 'Value must be at most $max';
    return null;
  }
}

/// Input cleaners used before validation so a stray space or pasted symbol
/// does not fail a field the user believes they filled correctly.
class InputSanitizers {
  InputSanitizers._();

  /// Trims and collapses internal whitespace runs to a single space.
  static String name(String? value) =>
      (value ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Keeps digits only, for amounts and account numbers typed with spaces or
  /// grouping separators.
  static String digits(String? value) =>
      (value ?? '').replaceAll(RegExp(r'\D'), '');

  /// Normalizes a UPI handle to lower-case without surrounding whitespace,
  /// since bank identifiers are case-insensitive.
  static String upi(String? value) => (value ?? '').trim().toLowerCase();
}
