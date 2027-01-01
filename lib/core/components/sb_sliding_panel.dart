import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A bottom-sliding panel: [child] fills the screen while a sheet of
/// [panelContent] — [panelHeight] tall, top-rounded with a shadow and a
/// 40x5 drag handle — slides up from the bottom over 350 ms with an
/// ease-out-cubic curve, dimming the background to 30% black.
///
/// Tapping the dimmed backdrop or the handle toggles the panel;
/// [panelContent] sits under the handle. While closed the panel is translated
/// off-screen and excluded from pointers and semantics, and the backdrop is
/// only in the tree while open or animating. Under reduced motion the slide
/// snaps. Non-finite or non-positive [panelHeight] renders as zero. The
/// backdrop is announced as a "Close panel" button and the handle as an
/// open/close button with its expanded state.
class SbSlidingPanel extends StatefulWidget {
  /// The base content behind the panel.
  final Widget child;

  /// The content shown inside the sliding panel.
  final Widget panelContent;

  /// Height of the panel; defaults to 300 and clamps to zero.
  final double panelHeight;

  const SbSlidingPanel({
    super.key,
    required this.child,
    required this.panelContent,
    this.panelHeight = 300.0,
  });

  @override
  State<SbSlidingPanel> createState() => _SbSlidingPanelState();
}

class _SbSlidingPanelState extends State<SbSlidingPanel>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  bool _isOpen = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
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

  void _togglePanel() {
    setState(() {
      _isOpen = !_isOpen;
      if (_reduceMotion) {
        _controller.value = _isOpen ? 1.0 : 0.0;
      } else if (_isOpen) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final panelHeight = widget.panelHeight.isFinite && widget.panelHeight > 0
        ? widget.panelHeight
        : 0.0;

    return Stack(
      children: [
        widget.child,

        // Backdrop overlay
        if (_isOpen || _controller.isAnimating)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return IgnorePointer(
                ignoring: !_isOpen,
                child: Semantics(
                  button: true,
                  label: 'Close panel',
                  onTap: _togglePanel,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: _togglePanel,
                    child: Container(
                      color: Colors.black.withValues(
                        alpha: 0.3 * _controller.value,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

        // The Sliding Panel. While closed it is translated off-screen but
        // still in the tree; keep it out of focus and the semantics tree.
        IgnorePointer(
          ignoring: !_isOpen,
          child: ExcludeSemantics(
            excluding: !_isOpen,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedBuilder(
                animation: _slideAnimation,
                builder: (context, child) {
                  return FractionalTranslation(
                    translation: Offset(0, _slideAnimation.value),
                    child: child,
                  );
                },
                child: Container(
                  height: panelHeight,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(SBRadius.xl),
                      topRight: Radius.circular(SBRadius.xl),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.shadow.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Semantics(
                        button: true,
                        expanded: _isOpen,
                        label: _isOpen ? 'Close panel' : 'Open panel',
                        onTap: _togglePanel,
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: _togglePanel,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: SBSpacing.md,
                            ),
                            child: Center(
                              child: Container(
                                width: 40,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: colorScheme.outlineVariant,
                                  borderRadius: BorderRadius.circular(
                                    SBRadius.full,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: widget.panelContent),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
