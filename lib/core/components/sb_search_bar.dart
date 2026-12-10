import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbSearchBar extends StatefulWidget {
  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final VoidCallback? onFilterTapped;

  /// Keyboard submit callback, e.g. to dismiss the keyboard or run a search
  /// on the first matching result.
  final ValueChanged<String>? onSubmitted;

  /// Optional external focus node so a parent can open the keyboard itself.
  final FocusNode? focusNode;

  /// Screen-reader label for the field; defaults to [hintText].
  final String? semanticsLabel;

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
  });

  @override
  State<SbSearchBar> createState() => _SbSearchBarState();
}

class _SbSearchBarState extends State<SbSearchBar> {
  TextEditingController? _listenedController;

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
    super.dispose();
  }

  /// The clear affordance depends on the controller's text, so the widget has
  /// to listen to it; a StatelessWidget only updated when the parent rebuilt,
  /// which left a stale clear button after the field was edited internally.
  void _bindController() {
    final controller = widget.controller;
    if (controller == null) return;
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
    final controller = widget.controller;
    controller?.clear();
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
    final hasText = widget.controller?.text.isNotEmpty ?? false;

    return Container(
      height: 48,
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
              label: widget.semanticsLabel ?? widget.hintText,
              child: TextField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                textInputAction: TextInputAction.search,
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
              onPressed: _clear,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          if (widget.onFilterTapped != null) ...[
            Container(width: 1, height: 24, color: colorScheme.outlineVariant),
            IconButton(
              icon: const Icon(Icons.tune_rounded, size: 20),
              color: colorScheme.primary,
              tooltip: 'Filter',
              onPressed: widget.onFilterTapped,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ],
        ],
      ),
    );
  }
}
