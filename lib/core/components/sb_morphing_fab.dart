import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A morphing action FAB: tapping it grows the circular button into a tall
/// pill over 400 ms while [openIcon] rotates 180 degrees and cross-fades
/// into [closeIcon], the pill lerps from [primaryColor] to
/// [secondaryColor], and [children] rise out of it in a staggered
/// ease-out-back cascade, scaling and fading in.
///
/// The box reserves the full expanded height so nothing shifts layout while
/// open; closed children ignore pointers and stay out of the semantics
/// tree. Under reduced motion the morph jumps straight between states. A
/// non-finite or non-positive [fabSize] falls back to 56. The toggle is
/// announced as "Open actions"/"Close actions" with its expanded state.
class SbMorphingFab extends StatefulWidget {
  /// Icon shown while closed; rotates and fades out as it opens.
  final Widget openIcon;

  /// Icon shown while open; fades in as it opens.
  final Widget closeIcon;

  /// Action widgets that rise out of the pill when open.
  final List<Widget> children;

  /// Fill color while closed; lerps to [secondaryColor] as it opens.
  final Color primaryColor;

  /// Fill color while open.
  final Color secondaryColor;

  /// Diameter of the collapsed button; defaults to 56.
  final double fabSize;

  const SbMorphingFab({
    super.key,
    this.openIcon = const Icon(Icons.add, color: Colors.white),
    this.closeIcon = const Icon(Icons.close, color: Colors.white),
    required this.children,
    this.primaryColor = Colors.blueAccent,
    this.secondaryColor = Colors.redAccent,
    this.fabSize = 56.0,
  });

  @override
  State<SbMorphingFab> createState() => _SbMorphingFabState();
}

class _SbMorphingFabState extends State<SbMorphingFab>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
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
    final fabSize = widget.fabSize.isFinite && widget.fabSize > 0
        ? widget.fabSize
        : 56.0;
    // Determine the total size needed when expanded
    // We assume vertical expansion upwards for a standard FAB layout
    final double expandedHeight =
        fabSize + (widget.children.length * (fabSize + 16.0));

    return SizedBox(
      width: fabSize,
      height:
          expandedHeight, // Fixed height to allow stack positioning without layout shifts
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // 1. The morphing background pill/container
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              // Morph from a circle (fabSize x fabSize) to a tall rounded rectangle
              final double currentHeight =
                  fabSize + (_controller.value * (expandedHeight - fabSize));
              // Color morphs from primary to secondary
              final Color? currentColor = Color.lerp(
                widget.primaryColor,
                widget.secondaryColor,
                _controller.value,
              );

              return Container(
                width: fabSize,
                height: currentHeight,
                decoration: BoxDecoration(
                  color: currentColor,
                  borderRadius: BorderRadius.circular(fabSize / 2),
                  boxShadow: [
                    BoxShadow(
                      color: (currentColor ?? Colors.black).withValues(
                        alpha: 0.3,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              );
            },
          ),

          // 2. The Children (MenuItems)
          // Positioned absolutely within the stack so they don't affect layout
          ...List.generate(widget.children.length, (index) {
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                // Staggered entrance animation
                final double start = (index / widget.children.length) * 0.5;
                final double end = start + 0.5;

                final CurvedAnimation curve = CurvedAnimation(
                  parent: _controller,
                  curve: Interval(start, end, curve: Curves.easeOutBack),
                );

                // Calculate the final Y position for this item
                // Bottom is 0, so higher index goes higher up
                final double targetBottom =
                    fabSize + 16.0 + (index * (fabSize * 0.8 + 16.0));
                final double currentBottom = curve.value * targetBottom;

                return Positioned(
                  bottom: currentBottom,
                  child: IgnorePointer(
                    ignoring: !_isOpen,
                    child: ExcludeSemantics(
                      excluding: !_isOpen,
                      child: Transform.scale(
                        scale: curve.value.clamp(
                          0.0,
                          1.0,
                        ), // Scale up as it appears
                        child: Opacity(
                          opacity: curve.value.clamp(0.0, 1.0),
                          child: SizedBox(
                            width: fabSize,
                            height: fabSize * 0.8, // Slightly smaller than FAB
                            child: Center(child: widget.children[index]),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          }),

          // 3. The Main Toggle Button (Stays at the bottom)
          Positioned(
            bottom: 0,
            child: Semantics(
              button: true,
              expanded: _isOpen,
              label: _isOpen ? 'Close actions' : 'Open actions',
              onTap: _toggle,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: _toggle,
                child: Container(
                  width: fabSize,
                  height: fabSize,
                  color: Colors.transparent, // Capture taps
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      // Rotate the icon as it opens
                      return Transform.rotate(
                        angle:
                            _controller.value * math.pi, // 180 degree rotation
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Opacity(
                              opacity: 1.0 - _controller.value,
                              child: widget.openIcon,
                            ),
                            Opacity(
                              opacity: _controller.value,
                              child: widget.closeIcon,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
