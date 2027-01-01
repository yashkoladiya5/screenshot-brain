import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A pill-shaped search bar: a leading magnifier, a text field (autocorrect
/// and suggestions disabled, search keyboard action), a clear button that
/// appears once text is entered, and an optional filter button behind a
/// divider.
///
/// Clearing calls both [onChanged] with an empty string and [onClear] so
/// list results always match the empty field; the bar listens to the
/// controller so the clear button stays in sync after internal edits. An
/// internal controller is managed when [controller] is null and re-bound
/// when the caller swaps controllers. [enabled] false disables the field and
/// every button. The field is announced with [semanticsLabel] (default
/// [hintText]); the clear button is labelled "Clear search" and the filter
/// button "Filter".
class SbSearchBar extends StatefulWidget {
  /// Optional external controller; an internal one is used when null.
  final TextEditingController? controller;

  /// Placeholder shown while empty; defaults to "Search...".
  final String hintText;

  /// Called with the current text on every edit and with '' when cleared.
  final ValueChanged<String>? onChanged;

  /// Called when the clear button is tapped, after [onChanged] receives ''.
  final VoidCallback? onClear;

  /// Shows a filter button when non-null; called when it is tapped.
  final VoidCallback? onFilterTapped;

  /// Keyboard submit callback, e.g. to dismiss the keyboard or run a search
  /// on the first matching result.
  final ValueChanged<String>? onSubmitted;

  /// Optional external focus node so a parent can open the keyboard itself.
  final FocusNode? focusNode;

  /// Screen-reader label for the field; defaults to [hintText].
  final String? semanticsLabel;

  /// Disables typing, clearing and filtering.
  final bool enabled;

  /// Requests keyboard focus when the bar is first shown.
  final bool autofocus;

  const SbSearchBar({
    super.key,
    this.controller,
    this.hintText = 'Search...',
    this.onChanged,
    this.onClear,
    this.onFilterTapped,
    this.onSubmitted,
    this.focusNode,
    this.semanticsLabel,
    this.enabled = true,
    this.autofocus = false,
  });

  @override
  State<SbSearchBar> createState() => _SbSearchBarState();
}

class _SbSearchBarState extends State<SbSearchBar> {
  TextEditingController? _listenedController;
  TextEditingController? _internalController;

  TextEditingController get _effectiveController =>
      widget.controller ?? (_internalController ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _bindController();
  }

  @override
  void didUpdateWidget(covariant SbSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _unbindController();
      _bindController();
    }
  }

  @override
  void dispose() {
    _unbindController();
    _internalController?.dispose();
    super.dispose();
  }

  /// The clear affordance depends on the controller's text, so the widget has
  /// to listen to it; a StatelessWidget only updated when the parent rebuilt,
  /// which left a stale clear button after the field was edited internally.
  void _bindController() {
    final controller = _effectiveController;
    _listenedController = controller;
    controller.addListener(_handleTextChanged);
  }

  void _unbindController() {
    _listenedController?.removeListener(_handleTextChanged);
    _listenedController = null;
  }

  void _handleTextChanged() {
    if (mounted) setState(() {});
  }

  void _clear() {
    _effectiveController.clear();
    // Programmatic clear does not run TextField.onChanged, so the owning
    // screen kept its stale query unless it also wired onClear. Notify both
    // channels so the results always match the empty field.
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasText = _effectiveController.text.isNotEmpty;

    return Container(
      height: SBSizes.searchBarHeight,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(SBRadius.full),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: SBSpacing.md),
          Icon(Icons.search_rounded, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: SBSpacing.sm),
          Expanded(
            child: Semantics(
              textField: true,
              enabled: widget.enabled,
              label: widget.semanticsLabel ?? widget.hintText,
              child: TextField(
                controller: _effectiveController,
                focusNode: widget.focusNode,
                autofocus: widget.autofocus,
                enabled: widget.enabled,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                textInputAction: TextInputAction.search,
                // Search queries are usually order codes or merchant names;
                // keyboard autocorrect silently rewrote them.
                autocorrect: false,
                enableSuggestions: false,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  hintStyle: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
          if (hasText)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              color: colorScheme.onSurfaceVariant,
              tooltip: 'Clear search',
              onPressed: widget.enabled ? _clear : null,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          if (widget.onFilterTapped != null) ...[
            Container(width: 1, height: 24, color: colorScheme.outlineVariant),
            IconButton(
              icon: const Icon(Icons.tune_rounded, size: 20),
              color: colorScheme.primary,
              tooltip: 'Filter',
              onPressed: widget.enabled ? widget.onFilterTapped : null,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ],
        ],
      ),
    );
  }
}
