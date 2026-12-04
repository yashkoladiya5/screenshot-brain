import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbLoading extends StatelessWidget {
  final String? message;

  /// Spinner diameter; defaults to 32.
  final double size;

  /// Compact mode drops the vertical gap for inline use in cards.
  final bool compact;

  const SbLoading({
    super.key,
    this.message,
    this.size = 32,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final heightBox = const SizedBox(height: SBSpacing.lg);
    final sizeMin = MainAxisSize.min;
    final hasMessage = (message ?? '').trim().isNotEmpty;
    return Semantics(
      label: hasMessage ? 'Loading. $message' : 'Loading',
      child: Center(
        child: Column(
          mainAxisSize: sizeMin,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: colorScheme.primary,
              ),
            ),
            if (hasMessage) ...[
              compact ? const SizedBox(height: SBSpacing.xs) : heightBox,
              Text(
                message!,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
