import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A full empty-state with a call to action: a large muted [icon] above a
/// bold [title] and [description], followed by a pill-shaped filled button
/// labelled [actionLabel] that invokes [onAction].
///
/// The column scrolls when the viewport is too short. The copy is announced
/// to screen readers as a live region "title. description" while the action
/// button stays reachable.
class SbEmptyStateAction extends StatelessWidget {
  /// Icon drawn large and muted above the copy.
  final IconData icon;

  /// Bold headline of the empty state.
  final String title;

  /// Supporting copy under the title.
  final String description;

  /// Text of the call-to-action button.
  final String actionLabel;

  /// Invoked when the action button is tapped.
  final VoidCallback onAction;

  const SbEmptyStateAction({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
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
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 64,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: SBSpacing.lg),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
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
              const SizedBox(height: SBSpacing.xl),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: SBSpacing.xl,
                    vertical: SBSpacing.md,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(SBRadius.full),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
