import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A screen header row: a bold [title] (two lines max, announced as a
/// header), optional [subtitle] beneath it, an optional [trailing] widget
/// at the trailing edge, and a circular back button when the route can pop.
///
/// [showBackButton] false hides the back button; [onBack] overrides its
/// default of popping the route, and [backSemanticLabel] (default "Back")
/// names it for screen readers. Title and subtitle clamp their text scales
/// to 1.3 / 1.2 and ellipsize, and a blank subtitle renders as absent.
class SbPageHeader extends StatelessWidget {
  /// Bold headline, clamped to two lines with ellipsis.
  final String title;

  /// Optional supporting line under the title, clamped to two lines.
  final String? subtitle;

  /// Optional widget at the trailing edge (e.g. an action icon).
  final Widget? trailing;

  /// Whether to show the back button when the route can pop; defaults to
  /// true.
  final bool showBackButton;

  /// Optional override for the back button; defaults to popping the route.
  final VoidCallback? onBack;

  /// Optional screen-reader label for the back button.
  final String? backSemanticLabel;

  const SbPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.showBackButton = true,
    this.onBack,
    this.backSemanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final canPop = Navigator.canPop(context);
    final trimmedSubtitle = subtitle?.trim();
    final hasSubtitle = trimmedSubtitle != null && trimmedSubtitle.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SBSpacing.md,
        vertical: SBSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showBackButton && canPop) ...[
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                tooltip: backSemanticLabel ?? 'Back',
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: colorScheme.onSurface,
                ),
                onPressed: onBack ?? () => Navigator.maybePop(context),
                splashRadius: 24,
              ),
            ),
            const SizedBox(width: SBSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.3),
                  ),
                ),
                if (hasSubtitle) ...[
                  const SizedBox(height: SBSpacing.xxs),
                  Text(
                    trimmedSubtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.2),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: SBSpacing.md),
            trailing!,
          ],
        ],
      ),
    );
  }
}
