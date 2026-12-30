import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A password text field: an obscured [TextFormField] with a visibility
/// toggle in its suffix that flips between hidden and visible text, with an
/// optional floating [labelText].
///
/// The field uses the visible-password keyboard and disables autocorrect and
/// suggestions so the secret never leaks into the keyboard's learned words.
/// [enabled] false disables the field and its toggle; [onChanged],
/// [onFieldSubmitted], [textInputAction] (default done) and [autofillHints]
/// pass through to the form field, and [validator] runs on validation. The
/// toggle's tooltip and screen-reader label come from
/// [visibilitySemanticsLabel], defaulting to "Show password"/"Hide password".
class SbPasswordField extends StatefulWidget {
  /// External controller for the field's text.
  final TextEditingController? controller;

  /// Placeholder shown while empty; defaults to "Password".
  final String hintText;

  /// Validation run on the entered text.
  final String? Function(String?)? validator;

  /// Optional floating label; the hint is used when omitted.
  final String? labelText;

  /// Disables the field and its visibility toggle.
  final bool enabled;

  /// Called with the current text on every edit.
  final ValueChanged<String>? onChanged;

  /// Called when the keyboard action is pressed.
  final ValueChanged<String>? onFieldSubmitted;

  /// Keyboard action; defaults to `done`.
  final TextInputAction textInputAction;

  /// Optional autofill hints (e.g. `AutofillHints.password`).
  final Iterable<String>? autofillHints;

  /// Screen-reader label for the visibility toggle.
  final String? visibilitySemanticsLabel;

  const SbPasswordField({
    super.key,
    this.controller,
    this.hintText = 'Password',
    this.validator,
    this.labelText,
    this.enabled = true,
    this.onChanged,
    this.onFieldSubmitted,
    this.textInputAction = TextInputAction.done,
    this.autofillHints,
    this.visibilitySemanticsLabel,
  });

  @override
  State<SbPasswordField> createState() => _SbPasswordFieldState();
}

class _SbPasswordFieldState extends State<SbPasswordField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return TextFormField(
      controller: widget.controller,
      obscureText: _obscureText,
      validator: widget.validator,
      enabled: widget.enabled,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      keyboardType: TextInputType.visiblePassword,
      // Password fields must never offer autocorrect suggestions: besides
      // leaking the secret into the keyboard's learned words, suggestions
      // changed the text behind the caller's back.
      autocorrect: false,
      enableSuggestions: false,
      style: theme.textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface),
      decoration: InputDecoration(
        hintText: widget.hintText,
        labelText: widget.labelText,
        hintStyle: theme.textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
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
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SBRadius.md),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        suffixIcon: IconButton(
          // The declared custom label was previously ignored, leaving
          // localised screens with an English-only toggle announcement.
          tooltip:
              widget.visibilitySemanticsLabel ??
              (_obscureText ? 'Show password' : 'Hide password'),
          icon: Icon(
            _obscureText
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: colorScheme.onSurfaceVariant,
          ),
          onPressed: widget.enabled
              ? () => setState(() => _obscureText = !_obscureText)
              : null,
        ),
      ),
    );
  }
}
