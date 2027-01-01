import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../design/tokens.dart';

/// Fixed label locale so month names do not switch with the device locale.
const String _dateLabelLocale = 'en_US';

/// A tappable date field: shows the selected date (or [placeholder]) and
/// opens a Material date picker on tap.
///
/// The picker window defaults to ±5 years around now; a reversed
/// [firstDate]/[lastDate] pair is swapped and an out-of-window selection is
/// clamped to the window, so the picker never asserts. When [onClear] is
/// given, a selected date also shows a clear affordance. [enabled] false
/// dims the button without changing layout.
class SbDatePickerButton extends StatelessWidget {
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final String placeholder;
  final DateTime? firstDate;
  final DateTime? lastDate;

  /// Icon shown before the label; defaults to a calendar glyph.
  final IconData icon;

  /// When true the trailing clear affordance is shown for a selected date.
  final VoidCallback? onClear;

  /// Disables the picker without removing it from the layout.
  final bool enabled;

  /// Optional accessibility label overriding the date/placeholder copy.
  final String? semanticLabel;

  const SbDatePickerButton({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.placeholder = 'Select Date',
    this.firstDate,
    this.lastDate,
    this.icon = Icons.calendar_month_rounded,
    this.onClear,
    this.enabled = true,
    this.semanticLabel,
  });

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    var first = firstDate ?? DateTime(now.year - 5);
    var last = lastDate ?? DateTime(now.year + 5);
    if (first.isAfter(last)) {
      // A reversed window would assert inside showDatePicker; swap it into a
      // valid range instead of crashing the tap.
      final swap = first;
      first = last;
      last = swap;
    }
    // showDatePicker asserts that initialDate lies inside firstDate..lastDate.
    // A stored date outside the window - any expense older than the default
    // five-year span - therefore threw the moment the button was tapped.
    var initialDate = selectedDate ?? now;
    if (initialDate.isBefore(first)) initialDate = first;
    if (initialDate.isAfter(last)) initialDate = last;

    // The app theme now carries a datePickerTheme (see app_theme.dart), so
    // the dialog inherits the palette directly; the old builder here only
    // re-wrapped the child in a Theme whose copyWith was a no-op.
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: first,
      lastDate: last,
    );

    if (picked != null && picked != selectedDate) {
      onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final hasDate = selectedDate != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label:
          semanticLabel ??
          (hasDate
              ? 'Date: ${DateFormat('MMM d, yyyy', _dateLabelLocale).format(selectedDate!)}'
              : placeholder),
      child: InkWell(
        onTap: enabled ? () => _pickDate(context) : null,
        borderRadius: BorderRadius.circular(SBRadius.md),
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: SBSpacing.md,
              vertical: SBSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(SBRadius.md),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: hasDate
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: SBSpacing.sm),
                Text(
                  hasDate
                      ? DateFormat(
                          'MMM d, yyyy',
                          _dateLabelLocale,
                        ).format(selectedDate!)
                      : placeholder,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: hasDate
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                    fontWeight: hasDate ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                if (hasDate && onClear != null) ...[
                  const SizedBox(width: SBSpacing.xs),
                  Semantics(
                    button: true,
                    label: 'Clear date',
                    child: Tooltip(
                      message: 'Clear date',
                      child: InkWell(
                        onTap: enabled ? onClear : null,
                        borderRadius: BorderRadius.circular(SBRadius.full),
                        child: Padding(
                          padding: const EdgeInsets.all(SBSpacing.xxs),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
