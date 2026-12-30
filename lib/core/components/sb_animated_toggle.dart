import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A pill toggle: a white knob slides left-to-right over
/// [SBAnimations.slow] while the track tweens between [inactiveColor] and
/// [activeColor], and the knob's [inactiveIcon]/[activeIcon] cross-fade and
/// scale with the slide.
///
/// Tapping calls [onChanged] with the inverted [value]; the host owns the
/// state. [enabled] false dims the pill to 50% and ignores taps. [expanded]
/// stretches the pill across its parent instead of the fixed 64x36 size.
/// Under reduced motion the slide snaps. Screen readers hear it as a
/// toggled/untoggled button labelled [semanticLabel] (default "Toggle").
class SbAnimatedToggle extends StatefulWidget {
  /// The current on/off state, owned by the host.
  final bool value;

  /// Called with the inverted state when the toggle is tapped.
  final ValueChanged<bool> onChanged;

  /// Track color when on; defaults to the theme's primary.
  final Color? activeColor;

  /// Track color when off; defaults to the theme's surface container.
  final Color? inactiveColor;

  /// Icon shown on the knob when on; defaults to a check. Set null to hide.
  final IconData? activeIcon;

  /// Icon shown on the knob when off; defaults to a close. Set null to hide.
  final IconData? inactiveIcon;

  /// Accessible label announced by screen readers.
  final String? semanticLabel;

  /// Disables taps and dims the control, e.g. while a settings save is in
  /// flight.
  final bool enabled;

  /// Stretch the pill across its parent instead of the fixed 64x36 size.
  final bool expanded;

  const SbAnimatedToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveColor,
    this.activeIcon = Icons.check_rounded,
    this.inactiveIcon = Icons.close_rounded,
    this.semanticLabel,
    this.enabled = true,
    this.expanded = false,
  });

  @override
  State<SbAnimatedToggle> createState() => _SbAnimatedToggleState();
}

class _SbAnimatedToggleState extends State<SbAnimatedToggle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Alignment> _alignmentAnimation;
  late Animation<Color?> _colorAnimation;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SBAnimations.slow,
    );

    _alignmentAnimation = AlignmentTween(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    if (widget.value) {
      _controller.value = 1.0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _rebuildColorAnimation();
  }

  void _rebuildColorAnimation() {
    final colorScheme = Theme.of(context).colorScheme;
    _colorAnimation = ColorTween(
      begin: widget.inactiveColor ?? colorScheme.surfaceContainerHighest,
      end: widget.activeColor ?? colorScheme.primary,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void didUpdateWidget(SbAnimatedToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeColor != oldWidget.activeColor ||
        widget.inactiveColor != oldWidget.inactiveColor) {
      // Colours are tweened from a cached animation; without rebuilding it a
      // theme/state colour change never reached the pill.
      _rebuildColorAnimation();
    }
    if (widget.value != oldWidget.value) {
      if (_reduceMotion) {
        _controller.value = widget.value ? 1.0 : 0.0;
      } else if (widget.value) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!widget.enabled) return;
    widget.onChanged(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: widget.value,
      enabled: widget.enabled,
      button: true,
      label: widget.semanticLabel ?? 'Toggle',
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          onTap: _toggle,
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Opacity(
                opacity: widget.enabled ? 1 : 0.5,
                child: Container(
                  width: widget.expanded ? double.infinity : 64.0,
                  height: 36.0,
                  padding: const EdgeInsets.all(4.0),
                  decoration: BoxDecoration(
                    color: _colorAnimation.value,
                    borderRadius: BorderRadius.circular(SBRadius.full),
                  ),
                  child: Align(
                    alignment: _alignmentAnimation.value,
                    child: Container(
                      width: 28.0,
                      height: 28.0,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Active Icon
                          if (widget.activeIcon != null)
                            Opacity(
                              opacity: _controller.value,
                              child: Transform.scale(
                                scale: _controller.value,
                                child: Icon(
                                  widget.activeIcon,
                                  size: 16,
                                  color: _colorAnimation.value,
                                ),
                              ),
                            ),
                          // Inactive Icon
                          if (widget.inactiveIcon != null)
                            Opacity(
                              opacity: 1.0 - _controller.value,
                              child: Transform.scale(
                                scale: 1.0 - _controller.value,
                                child: Icon(
                                  widget.inactiveIcon,
                                  size: 16,
                                  color: _colorAnimation.value,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
