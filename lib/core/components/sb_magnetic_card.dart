import 'package:flutter/material.dart';

/// A magnetic card: [child] on a rounded [backgroundColor] panel slides up
/// to [magneticStrength] pixels toward the hovering pointer, tracking the
/// cursor's normalized position within the card, and springs back
/// elastically over 500 ms on exit.
///
/// The shadow deepens while hovering and shifts opposite the movement to
/// sell the depth, and the box reserves strength*2 px of slack so the card
/// never clips while sliding. Non-finite or non-positive [width]/[height]
/// render as zero and a non-positive [magneticStrength] disables the pull.
/// Under reduced motion the card never moves.
class SbMagneticCard extends StatefulWidget {
  /// The content shown on the card, clipped to its corners.
  final Widget child;

  /// Width of the card; defaults to 300.
  final double width;

  /// Height of the card; defaults to 200.
  final double height;

  /// Maximum pixels the card slides toward the pointer; defaults to 20.
  final double magneticStrength;

  /// Fill color of the card; defaults to near-black.
  final Color backgroundColor;

  const SbMagneticCard({
    super.key,
    required this.child,
    this.width = 300.0,
    this.height = 200.0,
    this.magneticStrength = 20.0,
    this.backgroundColor = const Color(0xFF1E1E1E),
  });

  @override
  State<SbMagneticCard> createState() => _SbMagneticCardState();
}

class _SbMagneticCardState extends State<SbMagneticCard>
    with SingleTickerProviderStateMixin {
  Offset _currentOffset = Offset.zero;
  late AnimationController _resetController;
  late Animation<Offset> _resetAnimation;
  bool _isHovering = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _resetController.addListener(() {
      setState(() {
        _currentOffset = _resetAnimation.value;
      });
    });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _onPointerMove(Offset localPosition) {
    if (_reduceMotion) return;
    if (_resetController.isAnimating) {
      _resetController.stop();
    }

    // Calculate the distance of the cursor from the absolute center of the card
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final strength =
        widget.magneticStrength.isFinite && widget.magneticStrength > 0
        ? widget.magneticStrength
        : 0.0;
    final double centerX = width / 2;
    final double centerY = height / 2;
    if (centerX <= 0 || centerY <= 0) return;

    // Normalized distance from center (-1.0 to 1.0)
    final double normalizedX = ((localPosition.dx - centerX) / centerX).clamp(
      -1.0,
      1.0,
    );
    final double normalizedY = ((localPosition.dy - centerY) / centerY).clamp(
      -1.0,
      1.0,
    );

    setState(() {
      _isHovering = true;
      // Multiply the normalized vector by the magnetic strength
      _currentOffset = Offset(normalizedX * strength, normalizedY * strength);
    });
  }

  void _onPointerExit() {
    setState(() {
      _isHovering = false;
    });
    if (_reduceMotion) {
      _currentOffset = Offset.zero;
      return;
    }

    // Spring back to center
    _resetAnimation = Tween<Offset>(begin: _currentOffset, end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _resetController,
            curve: Curves
                .elasticOut, // Elastic curve for that bouncy magnetic snap
          ),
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
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final strength =
        widget.magneticStrength.isFinite && widget.magneticStrength > 0
        ? widget.magneticStrength
        : 0.0;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return MouseRegion(
      onHover: (event) => _onPointerMove(event.localPosition),
      onExit: (_) => _onPointerExit(),
      child: GestureDetector(
        onPanUpdate: (details) => _onPointerMove(details.localPosition),
        onPanEnd: (_) => _onPointerExit(),
        child: SizedBox(
          width: width + strength * 2, // Give space for movement
          height: height + strength * 2,
          child: Center(
            child: Transform.translate(
              offset: _currentOffset,
              child: AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: widget.backgroundColor,
                  borderRadius: BorderRadius.circular(16.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: _isHovering ? 0.3 : 0.1,
                      ),
                      blurRadius: _isHovering ? 20.0 : 10.0,
                      offset: Offset(
                        -_currentOffset.dx * 0.5,
                        -_currentOffset.dy * 0.5 + (_isHovering ? 10.0 : 5.0),
                      ), // Shadow shifts opposite to movement
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16.0),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
