import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbErrorView extends StatelessWidget {
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onRetry;

  /// Badge icon, overridable for warnings and offline states.
  final IconData icon;

  /// Accessibility announcement; defaults to `title. description`.
  final String? semanticsLabel;

  const SbErrorView({
    super.key,
    this.title = 'Something went wrong',
    this.description = 'We encountered an unexpected error. Please try again.',
    this.buttonText = 'Try Again',
    this.icon = Icons.error_outline_rounded,
    this.semanticsLabel,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final effectiveButtonText = buttonText.trim().isEmpty
        ? 'Try Again'
        : buttonText.trim();

    return Semantics(
      container: true,
      liveRegion: true,
      label: semanticsLabel ?? '$title. $description',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SBSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(SBSpacing.xl),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 64, color: colorScheme.error),
              ),
              const SizedBox(height: SBSpacing.xl),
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
              const SizedBox(height: SBSpacing.xl),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(effectiveButtonText),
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
