import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

/// A dark code panel: a header strip showing the [language] (or "CODE")
/// with a Copy button, over horizontally scrollable, selectable monospace
/// [code].
///
/// The Copy button puts [code] on the clipboard and confirms with a floating
/// snackbar ("Code copied to clipboard"), or reports failure when the
/// clipboard write throws; outside a Scaffold the confirmation is skipped
/// instead of throwing. [maxHeight] caps the code area and adds vertical
/// scrolling. The copy action is announced as "Copy code" (or
/// [copySemanticsLabel]).
class SbCodeBlock extends StatelessWidget {
  /// The code text, shown selectable in a monospace font.
  final String code;

  /// Language name shown uppercased in the header; defaults to "CODE".
  final String? language;

  /// Optional maximum height before the code scrolls vertically.
  final double? maxHeight;

  /// Screen-reader label for the copy action.
  final String? copySemanticsLabel;

  const SbCodeBlock({
    super.key,
    required this.code,
    this.language,
    this.maxHeight,
    this.copySemanticsLabel,
  });

  Future<void> _copyToClipboard(BuildContext context) async {
    try {
      await Clipboard.setData(ClipboardData(text: code));
    } catch (error, stack) {
      debugPrint('[CodeBlock] Copy failed: $error\n$stack');
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(const SnackBar(content: Text('Could not copy code')));
      return;
    }
    if (!context.mounted) return;
    // maybeOf: a code block embedded outside a Scaffold (a preview, a test)
    // used to throw from the copy tap and lose the confirmation entirely.
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: const Text('Code copied to clipboard'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SBRadius.sm),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Typically code blocks look better in a dark/monospaced theme
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark
        ? colorScheme.surfaceContainerHighest
        : Colors.grey.shade900;
    final textColor = isDark ? colorScheme.onSurface : Colors.grey.shade100;

    final codeView = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(SBSpacing.md),
      child: SelectableText(
        code,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontFamily: 'monospace',
          color: textColor,
          height: 1.5,
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(SBRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: Colors.black26,
            padding: const EdgeInsets.symmetric(
              horizontal: SBSpacing.md,
              vertical: SBSpacing.xs,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  language?.toUpperCase() ?? 'CODE',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: textColor.withValues(alpha: 0.7),
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                Semantics(
                  button: true,
                  label: copySemanticsLabel ?? 'Copy code',
                  child: InkWell(
                    onTap: () => _copyToClipboard(context),
                    borderRadius: BorderRadius.circular(SBRadius.sm),
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.content_copy_rounded,
                            size: 14,
                            color: textColor.withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Copy',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: textColor.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (maxHeight == null)
            codeView
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight!),
              child: SingleChildScrollView(child: codeView),
            ),
        ],
      ),
    );
  }
}
