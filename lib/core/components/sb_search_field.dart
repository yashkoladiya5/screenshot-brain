import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A rounded search text field: a filled pill with a search prefix icon, a
/// disabled-autocorrect text field using the search keyboard action, and a
/// trailing slot that shows a spinner while [isLoading], otherwise a clear
/// button once text is entered.
///
/// The spinner takes precedence over the clear button and is announced as a
/// live region "Searching". Clearing calls [onChanged] with '' and
/// [onClear]; the field re-binds its listener when the caller swaps
/// [controller] and manages (and disposes) an internal controller
/// otherwise. [enabled] false disables the field and the clear button; a
/// focused field gets a 1.5 px primary border.
class SbSearchField extends StatefulWidget {
  /// Optional external controller; an internal one is used when null.
  final TextEditingController? controller;

  /// Placeholder shown while empty; defaults to "Search...".
  final String hintText;

  /// Called with the current text on every edit and with '' when cleared.
  final ValueChanged<String>? onChanged;

  /// Called when the clear button is tapped, after [onChanged] receives ''.
  final VoidCallback? onClear;

  /// Whether the field requests focus on mount; defaults to false.
  final bool autofocus;

  /// Accessibility hint announced by screen readers.
  final String? semanticLabel;

  /// Renders a subtle loading spinner in the trailing slot while results
  /// refresh; takes precedence over the clear button.
  final bool isLoading;

  /// Disables the field and the clear affordance.
  final bool enabled;

  /// Keyboard submit callback.
  final ValueChanged<String>? onSubmitted;

  const SbSearchField({
    super.key,
    this.controller,
    this.hintText = 'Search...',
    this.onChanged,
    this.onClear,
    this.autofocus = false,
    this.semanticLabel,
    this.isLoading = false,
    this.enabled = true,
    this.onSubmitted,
  });

  @override
  State<SbSearchField> createState() => _SbSearchFieldState();
}

class _SbSearchFieldState extends State<SbSearchField> {
  late TextEditingController _controller;
  late bool _ownsController;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _bindController();
  }

  void _bindController() {
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TextEditingController();
    _hasText = _controller.text.isNotEmpty;
    _controller.addListener(_onTextChanged);
  }

  void _unbindController() {
    _controller.removeListener(_onTextChanged);
    if (_ownsController) _controller.dispose();
  }

  @override
  void didUpdateWidget(covariant SbSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      // The listener and the clear button stayed attached to the previous
      // controller, so a parent that swapped controllers saw a stale
      // has-text state and an unresponsive clear button.
      _unbindController();
      _bindController();
    }
  }

  @override
  void dispose() {
    _unbindController();
    super.dispose();
  }

  void _onTextChanged() {
    final hasText = _controller.text.isNotEmpty;
    if (_hasText != hasText) {
      setState(() {
        _hasText = hasText;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      label: widget.semanticLabel ?? widget.hintText,
      textField: true,
      enabled: widget.enabled,
      child: TextField(
        controller: _controller,
        autofocus: widget.autofocus,
        enabled: widget.enabled,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        textInputAction: TextInputAction.search,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintMaxLines: 1,
          hintStyle: theme.textTheme.bodyLarge?.copyWith(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 0,
            horizontal: SBSpacing.md,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: colorScheme.onSurfaceVariant,
          ),
          suffixIcon: widget.isLoading
              ? Semantics(
                  liveRegion: true,
                  label: 'Searching',
                  excludeSemantics: true,
                  child: const Padding(
                    padding: EdgeInsets.all(SBSpacing.md),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              : _hasText
              ? IconButton(
                  icon: Icon(
                    Icons.clear_rounded,
                    color: colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
                  tooltip: 'Clear search',
                  onPressed: widget.enabled
                      ? () {
                          _controller.clear();
                          widget.onChanged?.call('');
                          widget.onClear?.call();
                        }
                      : null,
                  splashRadius: 20,
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SBRadius.full),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SBRadius.full),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
          ),
        ),
      ),
    );
  }
}
