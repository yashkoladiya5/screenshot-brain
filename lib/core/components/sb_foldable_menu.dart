import 'package:flutter/material.dart';
import 'dart:math' as math;

class SbFoldableMenu extends StatefulWidget {
  final Widget header;
  final List<Widget> children;
  final double itemHeight;
  final Color baseColor;

  /// Optional accessibility label for the header.
  final String? semanticLabel;

  const SbFoldableMenu({
    super.key,
    required this.header,
    required this.children,
    this.itemHeight = 60.0,
    this.baseColor = const Color(0xFF2C2C2E),
    this.semanticLabel,
  });

  @override
  State<SbFoldableMenu> createState() => _SbFoldableMenuState();
}

class _SbFoldableMenuState extends State<SbFoldableMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isOpen = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    setState(() {
      _isOpen = !_isOpen;
    });
    if (_reduceMotion) {
      _controller.value = _isOpen ? 1.0 : 0.0;
    } else if (_isOpen) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemHeight = widget.itemHeight.isFinite && widget.itemHeight > 0
        ? widget.itemHeight
        : 0.0;
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The Header that you tap to open/close
        Semantics(
          button: true,
          expanded: _isOpen,
          label: widget.semanticLabel,
          onTap: _toggleMenu,
          child: GestureDetector(
            onTap: _toggleMenu,
            child: Container(
              height: itemHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                color: widget.baseColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(12),
                  topRight: const Radius.circular(12),
                  bottomLeft: Radius.circular(_isOpen ? 0 : 12),
                  bottomRight: Radius.circular(_isOpen ? 0 : 12),
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withValues(alpha: 0.1),
                    offset: const Offset(0, 4),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: widget.header,
            ),
          ),
        ),

        // The 3D Foldable Children. Folded rows are zero-height but still in
        // the tree, so keep them out of focus and the semantics tree.
        IgnorePointer(
          ignoring: !_isOpen,
          child: ExcludeSemantics(
            excluding: !_isOpen,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(widget.children.length, (index) {
                    // Calculate animation phase for this specific item
                    // Items fold down sequentially (cascade effect)
                    final double start = (index / widget.children.length) * 0.5;
                    final double end = start + 0.5;

                    final Animation<double> foldAnimation =
                        Tween<double>(begin: 0.0, end: 1.0).animate(
                          CurvedAnimation(
                            parent: _controller,
                            curve: Interval(
                              start,
                              end,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                        );

                    // When 0.0, it is folded up (-90 degrees). When 1.0, it is flat (0 degrees).
                    final double rotationAngle =
                        (1.0 - foldAnimation.value) * (math.pi / -2);

                    // Determine if this is the last item for border radius
                    final bool isLast = index == widget.children.length - 1;

                    return Align(
                      alignment: Alignment.topCenter,
                      // Height factor naturally clips/hides the item as it folds up
                      heightFactor: foldAnimation.value,
                      child: Transform(
                        alignment: Alignment.topCenter,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.001) // 3D Perspective
                          ..rotateX(rotationAngle),
                        child: Opacity(
                          opacity: (foldAnimation.value * 1.5).clamp(0.0, 1.0),
                          child: Container(
                            height: itemHeight,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: widget.baseColor.withValues(alpha: 0.95),
                              borderRadius: BorderRadius.only(
                                bottomLeft: Radius.circular(isLast ? 12 : 0),
                                bottomRight: Radius.circular(isLast ? 12 : 0),
                              ),
                              border: Border(
                                top: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  width: 1,
                                ),
                              ),
                            ),
                            child: widget.children[index],
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
