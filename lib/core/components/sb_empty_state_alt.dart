import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A compact empty-state placeholder: an icon in a tinted circle, a bold
/// title, supporting copy and an optional action button, all centered.
///
/// The whole column is exposed to screen readers as a single live region
/// labelled "title. description" with the title announced as a header, and
/// the content is wrapped in a scroll view so it degrades gracefully in
/// short viewports.
class SbEmptyStateAlt extends StatelessWidget {
  /// The icon shown in the tinted circle above the text.
  final IconData icon;

  /// The headline, announced to screen readers as a header.
  final String title;

  /// Supporting copy under the title.
  final String description;

  /// Optional widget (typically a button) shown below the text.
  final Widget? action;

  const SbEmptyStateAlt({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      container: true,
      liveRegion: true,
      label: '$title. $description',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SBSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(SBSpacing.lg),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.5,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 48,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: SBSpacing.lg),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: SBSpacing.sm),
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: SBSpacing.xl),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
