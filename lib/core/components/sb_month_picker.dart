import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A month picker: a year header with previous/next arrows above a 4x3 grid
/// of month tiles, selecting one through [onMonthSelected] with the first
/// of its month.
///
/// [firstDate] and [lastDate] bound the selectable months — tiles outside
/// render disabled and the year arrows clamp into range, and
/// [initialDate] is snapped to the first of its month inside the bounds (and
/// re-clamped when it changes). The selected tile fills with the primary
/// color; each tile is announced to screen readers as a selected/unselected,
/// enabled/disabled button labelled "Mon YYYY". Tile aspect ratio adapts to
/// the system text scale so large fonts cannot wrap "September".
class SbMonthPicker extends StatefulWidget {
  /// The month the picker opens on; clamped into the range and snapped to
  /// its first day.
  final DateTime initialDate;

  /// Called with the first day of the chosen month.
  final ValueChanged<DateTime> onMonthSelected;

  /// Earliest selectable month; null means unbounded.
  final DateTime? firstDate;

  /// Latest selectable month; null means unbounded.
  final DateTime? lastDate;

  const SbMonthPicker({
    super.key,
    required this.initialDate,
    required this.onMonthSelected,
    this.firstDate,
    this.lastDate,
  });

  @override
  State<SbMonthPicker> createState() => _SbMonthPickerState();
}

class _SbMonthPickerState extends State<SbMonthPicker> {
  late DateTime _currentDate;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _currentDate = _clampToBounds(widget.initialDate);
  }

  @override
  void didUpdateWidget(covariant SbMonthPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDate != oldWidget.initialDate) {
      _currentDate = _clampToBounds(widget.initialDate);
    }
  }

  /// Snaps an arbitrary date onto the first of its month inside the picker's
  /// inclusive range, so an initial date outside [firstDate]/[lastDate]
  /// cannot open the calendar on a fully disabled grid.
  DateTime _clampToBounds(DateTime date) {
    var result = DateTime(date.year, date.month);
    final min = _minMonth;
    final max = _maxMonth;
    if (min != null && result.isBefore(min)) result = min;
    if (max != null && result.isAfter(max)) result = max;
    return result;
  }

  /// First/last selectable month, respecting whichever bounds were supplied.
  DateTime? get _minMonth => widget.firstDate == null
      ? null
      : DateTime(widget.firstDate!.year, widget.firstDate!.month);

  DateTime? get _maxMonth => widget.lastDate == null
      ? null
      : DateTime(widget.lastDate!.year, widget.lastDate!.month);

  void _changeYear(int delta) {
    var next = DateTime(_currentDate.year + delta, _currentDate.month);
    final min = _minMonth;
    final max = _maxMonth;
    // Clamp instead of letting the header walk into years whose every month
    // is disabled; the old code let the user navigate outside the range.
    if (min != null && next.isBefore(min)) next = min;
    if (max != null && next.isAfter(max)) next = max;
    setState(() {
      _currentDate = next;
    });
  }

  void _selectMonth(int monthIndex) {
    final newDate = DateTime(_currentDate.year, monthIndex + 1);

    // Check bounds
    if (widget.firstDate != null &&
        newDate.isBefore(
          DateTime(widget.firstDate!.year, widget.firstDate!.month),
        )) {
      return;
    }
    if (widget.lastDate != null &&
        newDate.isAfter(
          DateTime(widget.lastDate!.year, widget.lastDate!.month),
        )) {
      return;
    }

    setState(() {
      _currentDate = newDate;
    });
    widget.onMonthSelected(_currentDate);
  }

  bool _isMonthDisabled(int monthIndex) {
    final date = DateTime(_currentDate.year, monthIndex + 1);
    if (widget.firstDate != null &&
        date.isBefore(
          DateTime(widget.firstDate!.year, widget.firstDate!.month),
        )) {
      return true;
    }
    if (widget.lastDate != null &&
        date.isAfter(DateTime(widget.lastDate!.year, widget.lastDate!.month))) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(SBSpacing.lg),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(SBRadius.xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Year Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Previous year',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => _changeYear(-1),
                color: colorScheme.onSurfaceVariant,
              ),
              Text(
                '${_currentDate.year}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              IconButton(
                tooltip: 'Next year',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => _changeYear(1),
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: SBSpacing.lg),
          // Months Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              // The fixed 1.5 ratio sizes each tile for the default font
              // scale: at the system large-font settings 'September' wrapped
              // onto a second line and overflowed its own cell.
              childAspectRatio:
                  1.5 / MediaQuery.textScalerOf(context).scale(1.0),
              crossAxisSpacing: SBSpacing.sm,
              mainAxisSpacing: SBSpacing.sm,
            ),
            itemCount: 12,
            itemBuilder: (context, index) {
              final isSelected = _currentDate.month == index + 1;
              final isDisabled = _isMonthDisabled(index);

              return Semantics(
                button: true,
                selected: isSelected,
                enabled: !isDisabled,
                label: '${_months[index]} ${_currentDate.year}',
                excludeSemantics: true,
                child: Material(
                  color: isSelected
                      ? colorScheme.primary
                      : (isDisabled
                            ? colorScheme.surfaceContainerHighest.withValues(
                                alpha: 0.3,
                              )
                            : Colors.transparent),
                  borderRadius: BorderRadius.circular(SBRadius.md),
                  child: InkWell(
                    onTap: isDisabled ? null : () => _selectMonth(index),
                    borderRadius: BorderRadius.circular(SBRadius.md),
                    child: Center(
                      child: Text(
                        _months[index],
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isSelected
                              ? colorScheme.onPrimary
                              : (isDisabled
                                    ? colorScheme.onSurfaceVariant.withValues(
                                        alpha: 0.3,
                                      )
                                    : colorScheme.onSurface),
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
