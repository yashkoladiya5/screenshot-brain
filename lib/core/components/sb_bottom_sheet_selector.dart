import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One selectable row of a [SbBottomSheetSelector]: a [label] carrying a
/// value of type [T], with an optional leading [icon] and [subtitle].
class SbBottomSheetOption<T> {
  /// The row's primary text.
  final String label;

  /// The value reported when the row is chosen.
  final T value;

  /// Optional leading icon, tinted with the primary color when selected.
  final IconData? icon;

  /// Optional secondary line under the label; ignored when blank.
  final String? subtitle;

  const SbBottomSheetOption({
    required this.label,
    required this.value,
    this.icon,
    this.subtitle,
  });
}

/// A modal-style bottom sheet body for choosing one of several typed
/// [options]: a drag handle, a bold title with a close button, a divider,
/// and a list of tiles where the selected option is highlighted with a
/// check icon.
///
/// The sheet is capped at 70% of the screen height and its list scrolls
/// within that; text scale factors are clamped so large system fonts cannot
/// overflow the rows. Use [show] to present it as a modal and receive the
/// chosen value.
class SbBottomSheetSelector<T> extends StatelessWidget {
  /// The sheet's title, announced to screen readers as a header.
  final String title;

  /// The selectable rows, in display order.
  final List<SbBottomSheetOption<T>> options;

  /// The value of the option to highlight as selected; may be null when
  /// nothing is selected yet.
  final T? selectedValue;

  /// Called with the chosen option's value when a row is tapped.
  final ValueChanged<T> onSelected;

  /// Copy shown when [options] is empty instead of a blank sheet body.
  final String emptyLabel;

  /// Optional screen-reader label for the sheet title.
  final String? semanticLabel;

  const SbBottomSheetSelector({
    super.key,
    required this.title,
    required this.options,
    required this.onSelected,
    this.selectedValue,
    this.emptyLabel = 'No options available',
    this.semanticLabel,
  });

  /// Presents this selector as a transparent-background modal bottom sheet
  /// and completes with the chosen value, or null when dismissed without
  /// choosing.
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required List<SbBottomSheetOption<T>> options,
    T? selectedValue,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SbBottomSheetSelector<T>(
          title: title,
          options: options,
          selectedValue: selectedValue,
          onSelected: (val) {
            Navigator.of(context).pop(val);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(SBRadius.xl),
          topRight: Radius.circular(SBRadius.xl),
        ),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          ExcludeSemantics(
            child: Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(
                  top: SBSpacing.sm,
                  bottom: SBSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(SBRadius.full),
                ),
              ),
            ),
          ),
          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SBSpacing.lg),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    label: semanticLabel ?? title,
                    excludeSemantics: true,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textScaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.3),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  color: colorScheme.onSurfaceVariant,
                  tooltip: 'Close',
                  onPressed: () => Navigator.maybePop(context),
                ),
              ],
            ),
          ),
          const Divider(),
          // List
          Flexible(
            child: options.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(SBSpacing.xxl),
                    child: Text(
                      emptyLabel,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: options.length,
                    padding: EdgeInsets.only(
                      top: SBSpacing.sm,
                      bottom: bottomPadding > 0 ? bottomPadding : SBSpacing.lg,
                    ),
                    itemBuilder: (context, index) {
                      final option = options[index];
                      final isSelected = option.value == selectedValue;
                      final subtitle = option.subtitle?.trim();
                      final hasSubtitle =
                          subtitle != null && subtitle.isNotEmpty;
                      final label = hasSubtitle
                          ? '${option.label}. $subtitle'
                          : option.label;

                      return Semantics(
                        button: true,
                        selected: isSelected,
                        label: label,
                        onTap: () => onSelected(option.value),
                        excludeSemantics: true,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: SBSpacing.lg,
                          ),
                          leading: option.icon != null
                              ? Icon(
                                  option.icon,
                                  color: isSelected
                                      ? colorScheme.primary
                                      : colorScheme.onSurfaceVariant,
                                )
                              : null,
                          title: Text(
                            option.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.onSurface,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 1.3),
                          ),
                          subtitle: hasSubtitle
                              ? Text(
                                  subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  textScaler: MediaQuery.textScalerOf(
                                    context,
                                  ).clamp(maxScaleFactor: 1.2),
                                )
                              : null,
                          trailing: isSelected
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: colorScheme.primary,
                                )
                              : null,
                          onTap: () => onSelected(option.value),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
