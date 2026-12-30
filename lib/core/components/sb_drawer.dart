import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// The app's standard navigation drawer: a surface-colored [Drawer] with
/// rounded right corners, an optional [header] above a divider, a scrollable
/// list of [children] and an optional [footer] below a divider, all inside a
/// SafeArea.
///
/// The whole drawer is announced to screen readers with [semanticLabel]
/// (default "Navigation menu"), which localised screens can override.
class SbDrawer extends StatelessWidget {
  /// Optional widget shown at the top of the drawer above a divider.
  final Widget? header;

  /// The navigation rows, scrollable between header and footer.
  final List<Widget> children;

  /// Optional widget pinned to the bottom below a divider.
  final Widget? footer;

  /// Accessibility label for the drawer; localised screens override it.
  final String semanticLabel;

  const SbDrawer({
    super.key,
    this.header,
    required this.children,
    this.footer,
    this.semanticLabel = 'Navigation menu',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      container: true,
      label: semanticLabel,
      child: Drawer(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(SBRadius.xl),
            bottomRight: Radius.circular(SBRadius.xl),
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null) ...[
                Padding(
                  padding: const EdgeInsets.all(SBSpacing.md),
                  child: header!,
                ),
                Divider(
                  height: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ],
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: SBSpacing.sm),
                  children: children,
                ),
              ),
              if (footer != null) ...[
                Divider(
                  height: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
                Padding(
                  padding: const EdgeInsets.all(SBSpacing.md),
                  child: footer!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
