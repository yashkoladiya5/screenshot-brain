import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbBottomSheetOption<T> {
  final String label;
  final T value;
  final IconData? icon;
  final String? subtitle;

  const SbBottomSheetOption({
    required this.label,
    required this.value,
    this.icon,
    this.subtitle,
  });
}

class SbBottomSheetSelector<T> extends StatelessWidget {
  final String title;
  final List<SbBottomSheetOption<T>> options;
  final T? selectedValue;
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
