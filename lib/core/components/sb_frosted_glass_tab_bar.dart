import 'package:flutter/material.dart';
import 'dart:ui';
import '../design/tokens.dart';

/// A pill-shaped tab bar with a frosted-glass [BackdropFilter] background
/// and a sliding indicator that animates between tabs (instantly under
/// reduced motion).
///
/// Tab labels are measured after the first frame so the indicator can track
/// text width; each tab is exposed to screen readers as a selected button.
/// [selectedIndex] is clamped into `0..tabs.length - 1` at build time and an
/// empty [tabs] list renders nothing selected, even though the constructor
/// asserts non-empty (asserts disappear in release builds).
class SbFrostedGlassTabBar extends StatefulWidget {
  /// The tab labels, rendered left to right.
  final List<String> tabs;

  /// The index of the selected tab.
  final int selectedIndex;

  /// Called with the new index when a tab is tapped.
  final ValueChanged<int> onTabChanged;

  /// The bar's height; defaults to `60`. Non-positive or non-finite values
  /// collapse the bar to zero height.
  final double height;

  /// The Gaussian blur strength applied to the background; defaults to
  /// `15`. Non-positive or non-finite values disable the blur.
  final double blurSigma;

  /// Text color of the selected tab; defaults to `colorScheme.onSurface`.
  final Color? activeTabColor;

  /// Text color of unselected tabs; defaults to 50% alpha
  /// `colorScheme.onSurface`.
  final Color? inactiveTabColor;

  /// Color of the sliding indicator; defaults to 60% alpha
  /// `colorScheme.surfaceContainerHighest`.
  final Color? indicatorColor;

  const SbFrostedGlassTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onTabChanged,
    this.height = 60.0,
    this.blurSigma = 15.0,
    this.activeTabColor,
    this.inactiveTabColor,
    this.indicatorColor,
  }) : assert(tabs.length > 0);

  @override
  State<SbFrostedGlassTabBar> createState() => _SbFrostedGlassTabBarState();
}

class _SbFrostedGlassTabBarState extends State<SbFrostedGlassTabBar> {
  // Store the keys of each tab to calculate exact widths and positions for the sliding indicator
  final List<GlobalKey> _tabKeys = [];
  double _indicatorPosition = 0.0;
  double _indicatorWidth = 0.0;
  bool _isInitialized = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < widget.tabs.length; i++) {
      _tabKeys.add(GlobalKey());
    }

    // We need to wait for the first frame to measure the text widths
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _updateIndicator(widget.selectedIndex);
      setState(() {
        _isInitialized = true;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(SbFrostedGlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If the tabs changed completely, we need to rebuild the keys
    if (widget.tabs.length != oldWidget.tabs.length) {
      _tabKeys.clear();
      for (int i = 0; i < widget.tabs.length; i++) {
        _tabKeys.add(GlobalKey());
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateIndicator(widget.selectedIndex);
      });
    } else if (widget.selectedIndex != oldWidget.selectedIndex &&
        _isInitialized) {
      _updateIndicator(widget.selectedIndex);
    }
  }

  void _updateIndicator(int index) {
    if (!mounted || index < 0 || index >= _tabKeys.length) return;

    final key = _tabKeys[index];
    final RenderBox? renderBox =
        key.currentContext?.findRenderObject() as RenderBox?;

    if (renderBox != null) {
      // Find the position relative to the Row (which is the parent)
      final RenderBox? parentBox = context.findRenderObject() as RenderBox?;
      if (parentBox != null) {
        final position = renderBox.localToGlobal(
          Offset.zero,
          ancestor: parentBox,
        );
        setState(() {
          _indicatorPosition = position.dx;
          _indicatorWidth = renderBox.size.width;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final activeColor = widget.activeTabColor ?? theme.colorScheme.onSurface;
    final inactiveColor =
        widget.inactiveTabColor ??
        theme.colorScheme.onSurface.withValues(alpha: 0.5);
    final highlight =
        widget.indicatorColor ??
        theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6);
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final sigma = widget.blurSigma.isFinite && widget.blurSigma > 0
        ? widget.blurSigma
        : 0.0;
    final selectedIndex = widget.tabs.isEmpty
        ? 0
        : widget.selectedIndex.clamp(0, widget.tabs.length - 1);

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SBRadius.full),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.2),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.1),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SBRadius.full),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: Container(
            color: theme.colorScheme.surface.withValues(
              alpha: 0.3,
            ), // Highly translucent base
            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
            child: Stack(
              children: [
                // Animated Sliding Indicator Background
                if (_isInitialized)
                  AnimatedPositioned(
                    duration: _reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    left: _indicatorPosition - 4, // Subtract padding
                    top: 0,
                    bottom: 0,
                    width: _indicatorWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        color: highlight,
                        borderRadius: BorderRadius.circular(SBRadius.full),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),

                // The actual Tab Text Buttons
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(widget.tabs.length, (index) {
                    final bool isSelected = selectedIndex == index;
                    return Semantics(
                      button: true,
                      selected: isSelected,
                      label: widget.tabs[index],
                      onTap: () => widget.onTabChanged(index),
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: () => widget.onTabChanged(index),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          key: _tabKeys[index],
                          padding: const EdgeInsets.symmetric(
                            horizontal: SBSpacing.xl,
                          ),
                          alignment: Alignment.center,
                          child: AnimatedDefaultTextStyle(
                            duration: _reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            // A custom TextTheme can omit titleSmall; the
                            // force-unwrap crashed every host that trimmed it.
                            style:
                                (theme.textTheme.titleSmall ??
                                        const TextStyle())
                                    .copyWith(
                                      color: isSelected
                                          ? activeColor
                                          : inactiveColor,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                            child: Text(widget.tabs[index]),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
