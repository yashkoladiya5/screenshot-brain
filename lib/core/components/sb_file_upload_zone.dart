import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

/// A file-upload drop zone: a rounded box with an icon badge, [title] and
/// [subtitle] that invokes [onTap] (with a light haptic) when tapped.
///
/// While [isUploading] the box tints, pulses (1 -> 1.02 over 1.5 s, frozen
/// under reduced motion), swaps to an upload icon with a determinate
/// [uploadProgress] ring (clamped to 0-1) and reports "Uploading... / NN%
/// complete"; taps are ignored. Idle, it invites the tap and shows the
/// folder icon. Screen readers hear a button labelled "title. subtitle" or
/// "Uploading, NN% complete", disabled while uploading.
class SbFileUploadZone extends StatefulWidget {
  /// Headline shown when idle; defaults to "Upload File".
  final String title;

  /// Instruction shown when idle; defaults to a tap-to-select hint.
  final String subtitle;

  /// Invoked when the idle zone is tapped.
  final VoidCallback onTap;

  /// Whether an upload is in flight; defaults to false.
  final bool isUploading;

  /// Upload fraction from 0.0 to 1.0; clamped, defaults to 0.0.
  final double uploadProgress;

  const SbFileUploadZone({
    super.key,
    this.title = 'Upload File',
    this.subtitle = 'Tap to select a file from your device',
    required this.onTap,
    this.isUploading = false,
    this.uploadProgress = 0.0,
  });

  @override
  State<SbFileUploadZone> createState() => _SbFileUploadZoneState();
}

class _SbFileUploadZoneState extends State<SbFileUploadZone>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _pulseController
        ..stop()
        ..value = 0.0;
    } else if (widget.isUploading && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(SbFileUploadZone oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isUploading != oldWidget.isUploading) {
      if (widget.isUploading && !_reduceMotion) {
        _pulseController.repeat(reverse: true);
      } else {
        _pulseController.stop();
        _pulseController.value = 0.0;
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // CircularProgressIndicator asserts on values outside 0..1, and OCR or
    // upload adapters can overshoot; clamp once for the bar and the label.
    final double progress = widget.uploadProgress.clamp(0.0, 1.0);
    final String semanticsLabel = widget.isUploading
        ? 'Uploading, ${(progress * 100).round()}% complete'
        : '${widget.title}. ${widget.subtitle}';

    return Semantics(
      button: true,
      enabled: !widget.isUploading,
      label: semanticsLabel,
      onTap: widget.isUploading
          ? null
          : () {
              HapticFeedback.lightImpact();
              widget.onTap();
            },
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.isUploading
            ? null
            : () {
                HapticFeedback.lightImpact();
                widget.onTap();
              },
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final scale = 1.0 + (_pulseController.value * 0.02);

            return Transform.scale(
              scale: scale,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(SBSpacing.xxl),
                decoration: BoxDecoration(
                  color: widget.isUploading
                      ? colorScheme.primaryContainer.withValues(alpha: 0.5)
                      : colorScheme.surface,
                  borderRadius: BorderRadius.circular(SBRadius.xl),
                  border: Border.all(
                    color: widget.isUploading
                        ? colorScheme.primary
                        : colorScheme.outlineVariant,
                    width: 2.0,
                    style: BorderStyle.solid,
                  ),
                  boxShadow: widget.isUploading
                      ? [
                          BoxShadow(
                            color: colorScheme.primary.withValues(
                              alpha: 0.15 * _pulseController.value,
                            ),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Icon Area
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        if (widget.isUploading)
                          SizedBox(
                            width: 64,
                            height: 64,
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 4,
                              backgroundColor: colorScheme.primary.withValues(
                                alpha: 0.2,
                              ),
                              color: colorScheme.primary,
                            ),
                          ),
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            widget.isUploading
                                ? Icons.cloud_upload_rounded
                                : Icons.folder_open_rounded,
                            color: colorScheme.primary,
                            size: 28,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SBSpacing.lg),
                    // Text Area
                    Text(
                      widget.isUploading ? 'Uploading...' : widget.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: SBSpacing.xs),
                    Text(
                      widget.isUploading
                          // Rounds against a clamped fraction: truncating showed
                          // '34% complete' under a 35% bar, and a progress above
                          // 1.0 rendered as '120% complete'.
                          ? '${(progress * 100).round()}% complete'
                          : widget.subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
