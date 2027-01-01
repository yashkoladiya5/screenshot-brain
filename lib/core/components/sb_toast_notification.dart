import 'package:flutter/material.dart';
import '../design/tokens.dart';
import 'dart:async';

/// Semantic tone of an [SbToastNotification]: which background color and
/// status icon it uses.
enum SbToastType {
  /// Success tone with a dark green background and check icon.
  success,

  /// Error tone with the theme's error color and alert icon.
  error,

  /// Warning tone with a dark orange background and warning icon.
  warning,

  /// Informational tone with the theme's primary color.
  info,
}

/// A toast notification that slides down from the top: [title] and optional
/// [message] sit beside a tone [icon] on a [type]-colored rounded panel with
/// a soft glow shadow.
///
/// On mount the toast bounces in over 400 ms (ease-out-back; instant under
/// reduced motion), then after [duration] it slides away and calls
/// [onDismissed] once — the close button can dismiss early, and a guard
/// ensures the callback fires only once when the timer and the button race.
/// The toast announces "title. message" as a live region (visual text
/// excluded) and the close button is labelled "Dismiss notification". Use
/// [show] to insert a ready-made toast at the top of the nearest overlay;
/// without an overlay ancestor the call is silently skipped.
class SbToastNotification extends StatefulWidget {
  /// Bold headline of the toast.
  final String title;

  /// Optional supporting message under the title.
  final String? message;

  /// Tone controlling background and icon; defaults to
  /// [SbToastType.info].
  final SbToastType type;

  /// How long the toast stays visible before auto-dismissing; defaults to
  /// 3 seconds.
  final Duration duration;

  /// Called once, after the exit animation finishes or an early close.
  final VoidCallback? onDismissed;

  const SbToastNotification({
    super.key,
    required this.title,
    this.message,
    this.type = SbToastType.info,
    this.duration = const Duration(seconds: 3),
    this.onDismissed,
  });

  /// Helper to easily show a toast via Overlay
  static void show(
    BuildContext context, {
    required String title,
    String? message,
    SbToastType type = SbToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.maybeOf(context);
    // Overlay.of throws when there is no overlay ancestor (e.g. a toast
    // requested from a detached widget); silently skip instead.
    if (overlay == null) return;
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.paddingOf(context).top + 16,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: SbToastNotification(
            title: title,
            message: message,
            type: type,
            duration: duration,
            onDismissed: () {
              overlayEntry.remove();
            },
          ),
        ),
      ),
    );

    overlay.insert(overlayEntry);
  }

  @override
  State<SbToastNotification> createState() => _SbToastNotificationState();
}

class _SbToastNotificationState extends State<SbToastNotification>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;
  Timer? _timer;
  bool _reduceMotion = false;

  /// Guards the single dismiss path: the timer and the close button can both
  /// fire, and `OverlayEntry.remove()` asserts when called twice.
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0.0, -1.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _controller.forward().then((_) {
      if (!mounted) return;
      _timer = Timer(widget.duration, () {
        if (mounted) {
          _dismiss();
        }
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller.value = 1.0;
    }
  }

  void _dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    _timer?.cancel();
    if (_reduceMotion) {
      _controller.value = 0.0;
      widget.onDismissed?.call();
      return;
    }
    _controller.reverse().then((_) {
      if (mounted) widget.onDismissed?.call();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Color _getBackgroundColor(ThemeData theme) {
    switch (widget.type) {
      case SbToastType.success:
        return Colors.green.shade800;
      case SbToastType.error:
        return theme.colorScheme.error;
      case SbToastType.warning:
        return Colors.orange.shade800;
      case SbToastType.info:
        return theme.colorScheme.primary;
    }
  }

  IconData _getIcon() {
    switch (widget.type) {
      case SbToastType.success:
        return Icons.check_circle_outline_rounded;
      case SbToastType.error:
        return Icons.error_outline_rounded;
      case SbToastType.warning:
        return Icons.warning_amber_rounded;
      case SbToastType.info:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = _getBackgroundColor(theme);

    return Semantics(
      liveRegion: true,
      label: widget.message == null
          ? widget.title
          : '${widget.title}. ${widget.message}',
      excludeSemantics: true,
      child: SlideTransition(
        position: _offsetAnimation,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(SBRadius.md),
            boxShadow: [
              BoxShadow(
                color: bgColor.withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(_getIcon(), color: Colors.white, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.message != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.message!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'Dismiss notification',
                onTap: _dismiss,
                child: GestureDetector(
                  onTap: _dismiss,
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white70,
                    size: 20,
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
