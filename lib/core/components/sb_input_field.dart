import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A labelled text field: a bold caption above a filled, rounded field
/// (focused primary border, error border when invalid) with optional
/// prefix/suffix widgets, error or helper text, and an optional hard length
/// limit.
///
/// The caption is excluded from semantics so screen readers announce the
/// field once, labelled [semanticLabel] or the label (with ", required"
/// appended when [isRequired], which also marks the caption with a red
/// asterisk). [errorText] replaces [helperText]; helper lines are clamped to
/// 1-6. A disabled field dims its caption to 50%. [textInputAction]
/// defaults to the next-field action.
class SbInputField extends StatelessWidget {
  /// Caption shown above the field and used as its screen-reader label.
  final String label;

  /// Placeholder shown while the field is empty.
  final String? hintText;

  /// External controller for the field's text.
  final TextEditingController? controller;

  /// Masks the entered characters for passwords; defaults to false.
  final bool obscureText;

  /// Keyboard layout; defaults to [TextInputType.text].
  final TextInputType keyboardType;

  /// Optional leading widget inside the field.
  final Widget? prefixIcon;

  /// Optional trailing widget inside the field.
  final Widget? suffixIcon;

  /// Error message shown under the field; replaces [helperText] when set.
  final String? errorText;

  /// Called with the current text on every edit.
  final ValueChanged<String>? onChanged;

  /// Hidden helper text shown under the field even without an error, e.g.
  /// "We never share this". Ignored while [errorText] is set.
  final String? helperText;

  /// Maximum number of lines the helper text may occupy.
  final int helperTextMaxLines;

  /// Whether the label is required and marked with an asterisk.
  final bool isRequired;

  /// Disables the field and dims the label.
  final bool enabled;

  /// Optional hard character limit.
  final int? maxLength;

  /// Keyboard action; defaults to `next` for single-line fields.
  final TextInputAction? textInputAction;

  /// Optional screen-reader label when [label] is abbreviated.
  final String? semanticLabel;

  const SbInputField({
    super.key,
    required this.label,
    this.hintText,
    this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.prefixIcon,
    this.suffixIcon,
    this.errorText,
    this.onChanged,
    this.helperText,
    this.helperTextMaxLines = 2,
    this.isRequired = false,
    this.enabled = true,
    this.maxLength,
    this.textInputAction,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The field's own Semantics node already announces the label, so the
        // visible caption is excluded to stop screen readers reading it twice
        // before the editable value.
        ExcludeSemantics(
          child: Row(
            children: [
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: enabled
                      ? colorScheme.onSurface
                      : colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
              if (isRequired)
                Text(
                  ' *',
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: SBSpacing.xs),
        Semantics(
          textField: true,
          enabled: enabled,
          label: semanticLabel ?? (isRequired ? '$label, required' : label),
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            onChanged: onChanged,
            enabled: enabled,
            maxLength: maxLength,
            textInputAction: textInputAction ?? TextInputAction.next,
            style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
              errorText: errorText,
              helperText: errorText == null ? helperText : null,
              helperMaxLines: helperTextMaxLines.clamp(1, 6),
              prefixIcon: prefixIcon,
              suffixIcon: suffixIcon,
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.5,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: SBSpacing.md,
                vertical: SBSpacing.md,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SBRadius.md),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SBRadius.md),
                borderSide: BorderSide.none,
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SBRadius.md),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SBRadius.md),
                borderSide: BorderSide(color: colorScheme.primary, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SBRadius.md),
                borderSide: BorderSide(color: colorScheme.error, width: 1.5),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SBRadius.md),
                borderSide: BorderSide(color: colorScheme.error, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
