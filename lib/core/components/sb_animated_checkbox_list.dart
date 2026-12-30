import 'package:flutter/material.dart';

/// A list of tappable [items] rendered as animated checkboxes: ticking a
/// row fills its box with [activeColor], springs the check mark in with an
/// elastic curve, and strikes the label through in the same color.
///
/// [onChanged] reports the selected items in [items] order after every tap;
/// the widget is uncontrolled, seeded from [initialSelection] (entries that
/// are not in [items] are dropped, and selections for removed rows are
/// cleared). [enabled] false dims nothing here but ignores taps. All
/// animations run instantly under reduced motion. Each row is exposed to
/// screen readers as a checked/unchecked toggle labelled with the item.
class SbAnimatedCheckboxList extends StatefulWidget {
  /// The row labels; also the order [onChanged] reports in.
  final List<String> items;

  /// Called with the selected items (in [items] order) after each tap.
  final ValueChanged<List<String>>? onChanged;

  /// Color of the checked box, check mark and struck-through label;
  /// defaults to blue accent.
  final Color activeColor;

  /// Items ticked when the list is first built (uncontrolled initial state).
  final List<String> initialSelection;

  /// Dims every row and ignores taps, e.g. while a save is in flight.
  final bool enabled;

  const SbAnimatedCheckboxList({
    super.key,
    required this.items,
    this.onChanged,
    this.activeColor = Colors.blueAccent,
    this.initialSelection = const [],
    this.enabled = true,
  });

  @override
  State<SbAnimatedCheckboxList> createState() => _SbAnimatedCheckboxListState();
}

class _SbAnimatedCheckboxListState extends State<SbAnimatedCheckboxList> {
  late final Set<String> _selectedItems = {
    for (final item in widget.initialSelection)
      if (widget.items.contains(item)) item,
  };

  @override
  void didUpdateWidget(SbAnimatedCheckboxList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      // Drop selections for rows that no longer exist so callbacks cannot
      // report stale values the list never rendered.
      _selectedItems.removeWhere((item) => !widget.items.contains(item));
    }
  }

  void _toggleItem(String item) {
    if (!widget.enabled) return;
    setState(() {
      if (_selectedItems.contains(item)) {
        _selectedItems.remove(item);
      } else {
        _selectedItems.add(item);
      }
    });
    widget.onChanged?.call([
      for (final item in widget.items)
        if (_selectedItems.contains(item)) item,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration checkDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 300);
    final Duration scaleDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final Duration textDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widget.items.map((item) {
        final bool isSelected = _selectedItems.contains(item);

        return Semantics(
          checked: isSelected,
          label: item,
          enabled: widget.enabled,
          onTap: widget.enabled ? () => _toggleItem(item) : null,
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => _toggleItem(item),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: checkDuration,
                    curve: Curves.easeOutBack,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? widget.activeColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6.0),
                      border: Border.all(
                        color: isSelected ? widget.activeColor : Colors.grey,
                        width: 2.0,
                      ),
                    ),
                    child: Center(
                      child: AnimatedScale(
                        scale: isSelected ? 1.0 : 0.0,
                        duration: scaleDuration,
                        curve: Curves.elasticOut,
                        child: const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  AnimatedDefaultTextStyle(
                    duration: textDuration,
                    style: TextStyle(
                      fontSize: 16,
                      color: isSelected ? widget.activeColor : Colors.black87,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      decoration: isSelected
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: widget.activeColor,
                      decorationThickness: 2.0,
                    ),
                    child: Text(item),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
