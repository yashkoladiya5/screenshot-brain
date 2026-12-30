import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

/// A magnetic button: its pill is pulled up to 24 px toward the hovering
/// cursor (scaled by [magnetStrength], clamped to 0-1) from a hover area 40
/// px larger than the button itself, and springs back elastically over 600
/// ms on exit.
///
/// Tapping invokes [onPressed]; the shadow deepens and leans against the
/// pull while hovering. Under reduced motion the pull is skipped entirely.
/// Colors default to the theme's primary, and non-finite or non-positive
/// [width]/[height] fall back to 150x50 with a zero radius. Screen readers
/// see a button labelled [semanticLabel].
class SbMagneticButton extends StatefulWidget {
  /// The button content, centered in the pill.
  final Widget child;

  /// Invoked when the button is tapped.
  final VoidCallback onPressed;

  /// Width of the pill; defaults to 150.
  final double width;

  /// Height of the pill; defaults to 50.
  final double height;

  /// Fraction of the 24 px maximum pull; 0.0-1.0, defaults to 0.5.
  final double magnetStrength;

  /// Fill color of the pill; defaults to the theme's primary.
  final Color? backgroundColor;

  /// Corner radius; defaults to fully rounded.
  final double borderRadius;

  /// Screen-reader label for the button.
  final String? semanticLabel;

  const SbMagneticButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.width = 150.0,
    this.height = 50.0,
    this.magnetStrength =
        0.5, // How far the button pulls towards cursor (0.0 to 1.0)
    this.backgroundColor,
    this.borderRadius = SBRadius.full,
    this.semanticLabel,
  });

  @override
  State<SbMagneticButton> createState() => _SbMagneticButtonState();
}

class _SbMagneticButtonState extends State<SbMagneticButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _resetController;
  late Animation<Offset> _resetAnimation;

  Offset _magnetOffset = Offset.zero;
  bool _isHovering = false;
  bool _reduceMotion = false;
  final GlobalKey _buttonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _resetAnimation = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _resetController, curve: Curves.elasticOut),
        );

    _resetController.addListener(() {
      if (_resetController.isAnimating) {
        setState(() {
          _magnetOffset = _resetAnimation.value;
        });
      }
    });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _onPointerMove(PointerEvent event) {
    if (_reduceMotion) return;
    final RenderBox? renderBox =
        _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    if (_resetController.isAnimating) {
      _resetController.stop();
    }

    // Convert the pointer into the button's own coordinates: the pan path
    // used to feed the outer (40px larger) container's local position into a
    // centre computed from the inner box, so the pull was permanently offset
    // by 20px. `globalToLocal` makes hover and drag paths agree.
    final local = renderBox.globalToLocal(event.position);
    final size = renderBox.size;
    final center = Offset(size.width / 2, size.height / 2);
    final strength = widget.magnetStrength.clamp(0.0, 1.0);
    const maxPull = 24.0;
    final dx = (local.dx - center.dx).clamp(-maxPull, maxPull);
    final dy = (local.dy - center.dy).clamp(-maxPull, maxPull);

    setState(() {
      _isHovering = true;
      // Pull button towards cursor based on strength
      _magnetOffset = Offset(dx * strength, dy * strength);
    });
  }

  void _onPointerExit() {
    setState(() {
      _isHovering = false;
    });

    // Animate back to center using elastic curve
    _resetAnimation = Tween<Offset>(begin: _magnetOffset, end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _resetController, curve: Curves.elasticOut),
        );

    _resetController.forward(from: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = widget.backgroundColor ?? theme.colorScheme.primary;
    // A negative/NaN radius asserted inside BorderRadius.circular.
    // A negative/NaN box size asserted inside the padded SizedBox.
    final double width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 150.0;
    final double height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 50.0;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;

    final activeOffset = _isHovering || _resetController.isAnimating
        ? _magnetOffset
        : Offset.zero;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: MouseRegion(
        onHover: _onPointerMove,
        onExit: (_) => _onPointerExit(),
        child: GestureDetector(
          onPanUpdate: (details) => _onPointerMove(
            PointerHoverEvent(position: details.globalPosition),
          ),
          onPanEnd: (_) => _onPointerExit(),
          child: Container(
            // We wrap in a slightly larger invisible container so the hover area
            // is larger than the button itself, making the magnetic pull start earlier
            width: width + 40,
            height: height + 40,
            color: Colors.transparent,
            alignment: Alignment.center,
            child: Transform.translate(
              offset: activeOffset,
              child: Container(
                key: _buttonKey,
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    BoxShadow(
                      color: bg.withValues(alpha: 0.4),
                      blurRadius: _isHovering ? 20 : 10,
                      spreadRadius: _isHovering ? 2 : 0,
                      offset: Offset(
                        _isHovering ? -activeOffset.dx * 0.5 : 0,
                        _isHovering ? -activeOffset.dy * 0.5 + 4 : 4,
                      ),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onPressed,
                    borderRadius: BorderRadius.circular(radius),
                    child: Center(
                      child: DefaultTextStyle(
                        style: (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
                          color: theme.colorScheme.onPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
