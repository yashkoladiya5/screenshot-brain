import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

/// A card-number text field: digits only, grouped in fours as you type (the
/// caret stays next to the digit it followed), limited to [maxDigits] and
/// advertised to password managers via the creditCardNumber autofill hint.
///
/// [onChanged] reports the formatted text on every edit; [validator] runs on
/// form validation; [enabled] false disables the field. The field is
/// announced with [semanticLabel] (default the [hintText]). Use
/// [detectBrand] to name the card brand from the first digits.
class SbCreditCardInput extends StatelessWidget {
  /// Optional external controller for the field's text.
  final TextEditingController? controller;

  /// Placeholder shown while empty; defaults to four bullet groups.
  final String hintText;

  /// Validation run on the entered text.
  final String? Function(String?)? validator;

  /// Number of digits accepted; 16 for most cards, 19 for some premium ones.
  final int maxDigits;

  /// Accessibility label; defaults to the hint.
  final String? semanticLabel;

  /// Disables the field.
  final bool enabled;

  /// Called with the formatted card number on every edit.
  final ValueChanged<String>? onChanged;

  const SbCreditCardInput({
    super.key,
    this.controller,
    this.hintText = '0000 0000 0000 0000',
    this.validator,
    this.maxDigits = 16,
    this.semanticLabel,
    this.enabled = true,
    this.onChanged,
  });

  /// Best-effort card brand from the first digits (IIN ranges). Returns null
  /// while the number is too short to tell; useful for badges next to the
  /// field and for Luhn-aware validators.
  static String? detectBrand(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 2) return null;
    final two = int.tryParse(digits.substring(0, 2)) ?? -1;
    if (digits.startsWith('4')) return 'Visa';
    if ((two >= 51 && two <= 55) || digits.startsWith('22')) {
      return 'Mastercard';
    }
    if (digits.startsWith('34') || digits.startsWith('37')) return 'Amex';
    if (digits.startsWith('6011') || digits.startsWith('65')) {
      return 'Discover';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      label: semanticLabel ?? hintText,
      textField: true,
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        onChanged: onChanged,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        // Password managers and OTP flows fill card numbers only when the
        // field advertises the right autofill semantics.
        autofillHints: const [AutofillHints.creditCardNumber],
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(maxDigits < 1 ? 16 : maxDigits),
          _CreditCardFormatter(),
        ],
        validator: validator,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurface,
          letterSpacing: 2.0, // Wider letter spacing for CC numbers
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: theme.textTheme.bodyLarge?.copyWith(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            letterSpacing: 2.0,
          ),
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: SBSpacing.md,
            vertical: SBSpacing.sm,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SBRadius.md),
            borderSide: BorderSide(color: colorScheme.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SBRadius.md),
            borderSide: BorderSide(color: colorScheme.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SBRadius.md),
            borderSide: BorderSide(color: colorScheme.primary, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SBRadius.md),
            borderSide: BorderSide(color: colorScheme.error),
          ),
          prefixIcon: Icon(
            Icons.credit_card_rounded,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _CreditCardFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    // Regroup from the digits only. The old loop walked the incoming string,
    // which still carries the separators this formatter inserted, and added a
    // space after every 4th *character*: '1234 5678' + '9' came back as
    // '1234  56,78 9'-style double spaces with the groups drifting by one.
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }

    final formatted = buffer.toString();
    // Keep the caret next to the digit it was after instead of always
    // jumping to the end; editing the middle of a number was impossible.
    final rawOffset = newValue.selection.baseOffset.clamp(0, text.length);
    final digitsBefore = text
        .substring(0, rawOffset)
        .replaceAll(RegExp(r'\D'), '')
        .length;
    var offset = formatted.length;
    if (digitsBefore > 0) {
      var seen = 0;
      for (var i = 0; i < formatted.length; i++) {
        if (RegExp(r'\d').hasMatch(formatted[i])) seen++;
        if (seen == digitsBefore) {
          offset = i + 1;
          break;
        }
      }
    } else {
      offset = 0;
    }
    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
