import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../design/tokens.dart';

/// Fixed label locale so month names do not switch with the device locale.
const String _dateLabelLocale = 'en_US';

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

  const SbDatePickerButton({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.placeholder = 'Select Date',
    this.firstDate,
    this.lastDate,
    this.icon = Icons.calendar_month_rounded,
    this.onClear,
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

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: first,
      lastDate: last,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).colorScheme.primary,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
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
      label: hasDate
          ? 'Date: ${DateFormat('MMM d, yyyy', _dateLabelLocale).format(selectedDate!)}'
          : placeholder,
      child: InkWell(
        onTap: () => _pickDate(context),
        borderRadius: BorderRadius.circular(SBRadius.md),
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
                  child: InkWell(
                    onTap: onClear,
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
              ],
            ],
          ),
        ),
      ),
    );
  }
}
