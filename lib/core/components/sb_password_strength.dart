import 'package:flutter/material.dart';
import '../design/tokens.dart';

enum SbPasswordStrength { none, weak, fair, good, strong }

class SbPasswordStrengthMeter extends StatefulWidget {
  final String password;
  final double width;
  final int minLength;
  final bool requireUppercase;
  final bool requireNumbers;
  final bool requireSpecialChars;

  const SbPasswordStrengthMeter({
    super.key,
    required this.password,
    this.width = double.infinity,
    this.minLength = 8,
    this.requireUppercase = true,
    this.requireNumbers = true,
    this.requireSpecialChars = true,
  });

  @override
  State<SbPasswordStrengthMeter> createState() => _SbPasswordStrengthMeterState();
}

class _SbPasswordStrengthMeterState extends State<SbPasswordStrengthMeter> {
  SbPasswordStrength _strength = SbPasswordStrength.none;

  @override
  void initState() {
    super.initState();
    // No setState during init: the field is computed directly before the
    // first build instead.
    _strength = _evaluate(widget.password);
  }

  @override
  void didUpdateWidget(SbPasswordStrengthMeter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.password != oldWidget.password) {
      final next = _evaluate(widget.password);
      if (next != _strength) {
        setState(() => _strength = next);
      }
    }
  }

  SbPasswordStrength _evaluate(String password) {
    if (password.isEmpty) return SbPasswordStrength.none;

    int score = 0;

    // Length check
    if (password.length >= widget.minLength) score++;
    if (password.length >= widget.minLength + 4) score++; // Bonus for extra length

    // Character variety checks
    if (widget.requireUppercase && RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (widget.requireNumbers && RegExp(r'[0-9]').hasMatch(password)) score++;
    if (widget.requireSpecialChars && RegExp(r'[!@#\$&*~%]').hasMatch(password)) score++;

    if (score <= 1) return SbPasswordStrength.weak;
    if (score <= 3) return SbPasswordStrength.fair;
    if (score == 4) return SbPasswordStrength.good;
    return SbPasswordStrength.strong;
  }

  Color _getStrengthColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dark = colorScheme.brightness == Brightness.dark;
    switch (_strength) {
      case SbPasswordStrength.none:
        return Colors.transparent;
      // Fixed shade-400 palette ignored dark mode entirely. These tones stay
      // readable in both themes and, unlike the app's theme extension, do not
      // require the full ScreenshotBrain theme to be installed (the meter
      // used to crash with a null-check when hosted under a plain
      // MaterialApp theme).
      case SbPasswordStrength.weak:
        return colorScheme.error;
      case SbPasswordStrength.fair:
        return dark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
      case SbPasswordStrength.good:
        return colorScheme.primary;
      case SbPasswordStrength.strong:
        return dark ? const Color(0xFF10B981) : const Color(0xFF059669);
    }
  }

  String _getStrengthLabel() {
    switch (_strength) {
      case SbPasswordStrength.none:
        return '';
      case SbPasswordStrength.weak:
        return 'Weak';
      case SbPasswordStrength.fair:
        return 'Fair';
      case SbPasswordStrength.good:
        return 'Good';
      case SbPasswordStrength.strong:
        return 'Strong';
    }
  }
  
  double _getStrengthPercentage() {
    switch (_strength) {
      case SbPasswordStrength.none: return 0.0;
      case SbPasswordStrength.weak: return 0.25;
      case SbPasswordStrength.fair: return 0.5;
      case SbPasswordStrength.good: return 0.75;
      case SbPasswordStrength.strong: return 1.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inactive = theme.colorScheme.surfaceContainerHighest;
    final activeColor = _getStrengthColor(context);
    final label = _getStrengthLabel();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animationDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 300);

    // The bars are purely visual; without a live region the strength state
    // is silent for screen-reader users typing a password.
    return Semantics(
      container: true,
      liveRegion: true,
      label: label.isEmpty ? 'Password strength: empty' : 'Password strength: $label',
      excludeSemantics: true,
      child: SizedBox(
      // Negative width asserted inside the SizedBox.
      width: widget.width.isFinite && widget.width > 0
          ? widget.width
          : 0.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Password Strength',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
              AnimatedSwitcher(
                duration: animationDuration,
                child: Text(
                  label,
                  key: ValueKey<SbPasswordStrength>(_strength),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: activeColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SBSpacing.xs),
          Row(
            children: List.generate(4, (index) {
              final threshold = (index + 1) * 0.25;
              final currentPct = _getStrengthPercentage();

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index < 3 ? SBSpacing.xs : 0,
                  ),
                  child: AnimatedContainer(
                    duration: animationDuration,
                    curve: Curves.easeOutCubic,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: currentPct >= threshold ? activeColor : inactive,
                      borderRadius: BorderRadius.circular(2.0),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
      ),
    );
  }
}
