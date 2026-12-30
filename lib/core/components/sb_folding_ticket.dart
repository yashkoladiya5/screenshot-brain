import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A two-panel ticket that folds open: tapping flips the bottom cover
/// ([bottomHalf]) upward around the middle edge over 600 ms — a 0 to 180
/// degree rotation — hiding the cover past 90 degrees to reveal the
/// stationary interior.
///
/// The top cover ([topHalf]) stays put, while [innerTop] and [innerBottom]
/// are always painted in the upper and lower halves beneath the covers.
/// Under reduced motion the flip snaps, and non-finite or non-positive
/// [width]/[height] values render as zero. The whole ticket is announced to
/// screen readers as a button labelled "Folding ticket" with its expanded
/// state.
class SbFoldingTicket extends StatefulWidget {
  /// Cover of the top half; stays stationary.
  final Widget topHalf;

  /// Cover of the bottom half; folds upward when tapped.
  final Widget bottomHalf;

  /// Content revealed in the top half once the ticket opens.
  final Widget innerTop;

  /// Content revealed in the bottom half once the ticket opens.
  final Widget innerBottom;

  /// Ticket width; defaults to 300.
  final double width;

  /// Total ticket height; each half gets half of it. Defaults to 400.
  final double height;

  const SbFoldingTicket({
    super.key,
    required this.topHalf,
    required this.bottomHalf,
    required this.innerTop,
    required this.innerBottom,
    this.width = 300,
    this.height = 400,
  });

  @override
  State<SbFoldingTicket> createState() => _SbFoldingTicketState();
}

class _SbFoldingTicketState extends State<SbFoldingTicket>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _isOpen = !_isOpen;
    });
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = _isOpen ? 1.0 : 0.0;
    } else if (_isOpen) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    return Semantics(
      button: true,
      expanded: _isOpen,
      label: 'Folding ticket',
      onTap: _toggle,
      child: GestureDetector(
        onTap: _toggle,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            // The rotation goes from 0 to 180 degrees (pi radians)
            final angle = _controller.value * math.pi;

            return SizedBox(
              width: width,
              height: height,
              child: Stack(
                children: [
                  // 1. The Bottom Inner Content (Always stationary at the bottom)
                  Positioned(
                    top: height / 2,
                    left: 0,
                    right: 0,
                    height: height / 2,
                    child: widget.innerBottom,
                  ),

                  // 2. The Top Inner Content (Always stationary at the top)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: height / 2,
                    child: widget.innerTop,
                  ),

                  // 3. The Top Cover (Stationary)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: height / 2,
                    child: widget.topHalf,
                  ),

                  // 4. The Bottom Cover (This folds up!)
                  // We anchor the transform at the top of this half (which is the middle of the ticket)
                  Positioned(
                    top: height / 2,
                    left: 0,
                    right: 0,
                    height: height / 2,
                    child: Transform(
                      alignment: Alignment.topCenter,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.002) // Perspective
                        ..rotateX(-angle), // Rotate upwards
                      child: angle > math.pi / 2
                          ? const SizedBox.shrink() // Hide when folded past 90 degrees so we can see inside
                          : widget.bottomHalf,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
