import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A multiline form field: a bold caption above a filled, rounded text area
/// (no border; 2 px primary focus, 1.5-2 px error borders) that starts with
/// sentence capitalization and grows between [minLines] and [maxLines],
/// showing [errorText] when invalid and a counter when [maxLength] is set.
///
/// [minLines] is floored at 1 and [maxLines] is raised to at least
/// [minLines] so a responsive layout cannot compute an invalid pair. The
/// caption is excluded from semantics and the field is announced once with
/// [semanticLabel] or the label; a disabled field dims its caption to 50%.
/// [autofocus] requests focus on mount.
class SbTextArea extends StatelessWidget {
  /// Caption above the field, used as its screen-reader label.
  final String label;

  /// Placeholder shown while empty.
  final String? hintText;

  /// External controller for the field's text.
  final TextEditingController? controller;

  /// Minimum visible lines; values below 1 are treated as 1. Defaults to 3.
  final int minLines;

  /// Maximum visible lines before scrolling; defaults to 5 and never drops
  /// below [minLines].
  final int maxLines;

  /// Error message shown under the field.
  final String? errorText;

  /// Called with the current text on every edit.
  final ValueChanged<String>? onChanged;

  /// Disables the field without changing the layout.
  final bool enabled;

  /// Optional hard character limit, with the platform counter shown when set.
  final int? maxLength;

  /// Requests focus when the field is first shown.
  final bool autofocus;

  /// Optional accessibility label; defaults to [label].
  final String? semanticLabel;

  const SbTextArea({
    super.key,
    required this.label,
    this.hintText,
    this.controller,
    this.minLines = 3,
    this.maxLines = 5,
    this.errorText,
    this.onChanged,
    this.enabled = true,
    this.maxLength,
    this.autofocus = false,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    // TextField asserts when maxLines < minLines; a caller sizing the area
    // from a responsive layout can easily compute such a pair, so normalize
    // it instead of crashing the form.
    final effectiveMin = minLines < 1 ? 1 : minLines;
    final effectiveMax = maxLines < effectiveMin ? effectiveMin : maxLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: enabled
                  ? colorScheme.onSurface
                  : colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
        const SizedBox(height: SBSpacing.xs),
        Semantics(
          textField: true,
          enabled: enabled,
          label: semanticLabel ?? label,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            enabled: enabled,
            autofocus: autofocus,
            maxLength: maxLength,
            minLines: effectiveMin,
            maxLines: effectiveMax,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
              errorText: errorText,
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
