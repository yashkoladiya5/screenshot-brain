import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One tab of an [SbWaterDropNav]: an [icon] shown when unselected, an
/// [activeIcon] shown while selected and an optional [label] shown beneath
/// unselected icons and used as the screen-reader name (default "Tab N").
class SbWaterDropNavItem {
  /// Icon shown when the tab is not selected.
  final IconData icon;

  /// Icon shown while the tab is selected (in white, lifted into the drop).
  final IconData activeIcon;

  /// Optional caption under the icon; hidden while selected and read by
  /// screen readers instead of the default "Tab N".
  final String? label;

  const SbWaterDropNavItem({
    required this.icon,
    required this.activeIcon,
    this.label,
  });
}

/// A bottom navigation bar with a water-drop highlight: when [selectedIndex]
/// changes, a 22 px [waterDropColor] bubble glides from the previous tab to
/// the new one over 400 ms with an ease-in-out-cubic curve and a sine bounce
/// while the selected 28 px icon lifts 12 px into it (300 ms ease-out-cubic,
/// swapping to its active icon in white).
///
/// [selectedIndex] is clamped into range. Unselected icons show their small
/// bold labels beneath; tapping a different tab reports through
/// [onItemSelected] (tapping the current tab does nothing). Under reduced
/// motion both the drop and the lift snap. The bar is 70 px tall with a soft
/// top shadow; colors default to the theme's surface, primary and a
/// half-alpha on-surface-variant. Each tab is a selected/unselected button
/// labelled from its item (or "Tab N"). Requires 2-5 items (asserted), and
/// the painter guards against an empty list.
class SbWaterDropNav extends StatefulWidget {
  /// The tabs, 2-5 entries.
  final List<SbWaterDropNavItem> items;

  /// Index of the selected tab; clamped into range.
  final int selectedIndex;

  /// Called with the tapped tab's index when it differs from the current
  /// one.
  final ValueChanged<int> onItemSelected;

  /// Fill color of the bar; defaults to the theme's surface.
  final Color? backgroundColor;

  /// Color used for the drop and as the default for [waterDropColor];
  /// defaults to the theme's primary.
  final Color? activeColor;

  /// Color of unselected icons and labels; defaults to a half-alpha
  /// on-surface-variant.
  final Color? inactiveColor;

  /// Color of the animating water drop bubble; defaults to [activeColor].
  final Color? waterDropColor;

  const SbWaterDropNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
    this.backgroundColor,
    this.activeColor,
    this.inactiveColor,
    this.waterDropColor,
  }) : assert(items.length >= 2 && items.length <= 5);

  @override
  State<SbWaterDropNav> createState() => _SbWaterDropNavState();
}

class _SbWaterDropNavState extends State<SbWaterDropNav>
    with TickerProviderStateMixin {
  late AnimationController _dropController;
  late Animation<double> _dropAnimation;

  int _previousIndex = 0;
  bool _reduceMotion = false;

  int get _selectedIndex => widget.items.isEmpty
      ? 0
      : widget.selectedIndex.clamp(0, widget.items.length - 1);

  @override
  void initState() {
    super.initState();
    _previousIndex = widget.selectedIndex;

    _dropController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _dropAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _dropController, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(SbWaterDropNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      _previousIndex = oldWidget.selectedIndex;
      if (_reduceMotion) {
        _dropController.value = 1.0;
      } else {
        _dropController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _dropController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bg = widget.backgroundColor ?? colorScheme.surface;
    final active = widget.activeColor ?? colorScheme.primary;
    final inactive =
        widget.inactiveColor ??
        colorScheme.onSurfaceVariant.withValues(alpha: 0.5);
    final dropColor = widget.waterDropColor ?? active;
    final selectedIndex = _selectedIndex;

    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: bg,
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Stack(
        children: [
          // The Animated Water Drop Background
          AnimatedBuilder(
            animation: _dropAnimation,
            builder: (context, child) {
              return CustomPaint(
                size: Size.infinite,
                painter: _WaterDropPainter(
                  itemsCount: widget.items.length,
                  selectedIndex: selectedIndex,
                  previousIndex: _previousIndex,
                  progress: _dropAnimation.value,
                  color: dropColor,
                ),
              );
            },
          ),

          // The Icons
          Row(
            children: List.generate(widget.items.length, (index) {
              final isSelected = index == selectedIndex;
              final item = widget.items[index];

              return Expanded(
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: item.label ?? 'Tab ${index + 1}',
                  onTap: () {
                    if (index != selectedIndex) {
                      widget.onItemSelected(index);
                    }
                  },
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (index != selectedIndex) {
                        widget.onItemSelected(index);
                      }
                    },
                    child: AnimatedContainer(
                      duration: _reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      // Shift the icon up slightly when selected to sit in the drop
                      transform: Matrix4.translationValues(
                        0,
                        isSelected ? -12 : 0,
                        0,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            color: isSelected ? Colors.white : inactive,
                            size: 28,
                          ),
                          if (item.label != null && !isSelected) ...[
                            const SizedBox(height: 4),
                            Text(
                              item.label!,
                              style: TextStyle(
                                color: inactive,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _WaterDropPainter extends CustomPainter {
  final int itemsCount;
  final int selectedIndex;
  final int previousIndex;
  final double progress;
  final Color color;

  _WaterDropPainter({
    required this.itemsCount,
    required this.selectedIndex,
    required this.previousIndex,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // A transient empty item list divided by zero and painted NaN beziers.
    if (itemsCount <= 0 || size.width <= 0 || size.height <= 0) return;
    final double sectionWidth = size.width / itemsCount;

    // Calculate current horizontal position smoothly moving between previous and new
    final double previousCenterX =
        (previousIndex * sectionWidth) + (sectionWidth / 2);
    final double targetCenterX =
        (selectedIndex * sectionWidth) + (sectionWidth / 2);

    final double currentCenterX =
        previousCenterX + ((targetCenterX - previousCenterX) * progress);

    // Draw the water drop shape at the current centerX
    final path = Path();

    // We draw a drop shape protruding slightly upwards
    final double dropY = 15.0; // How high the drop goes above the bar
    final double dropWidth = 35.0;

    path.moveTo(0, dropY);

    // Draw flat line to left side of drop
    path.lineTo(currentCenterX - dropWidth, dropY);

    // Draw smooth bezier curve up and around for the drop
    path.cubicTo(
      currentCenterX - (dropWidth / 2),
      dropY, // Control 1
      currentCenterX - (dropWidth / 2),
      -5, // Control 2
      currentCenterX,
      -5, // Point
    );

    path.cubicTo(
      currentCenterX + (dropWidth / 2),
      -5, // Control 1
      currentCenterX + (dropWidth / 2),
      dropY, // Control 2
      currentCenterX + dropWidth,
      dropY, // Point
    );

    // Draw flat line to end
    path.lineTo(size.width, dropY);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    // To make it look like a floating bubble inside the bar rather than a cut-out,
    // we actually just draw a circle that moves
    final circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // The "bounce" effect during transition
    final double bounceOffset = math.sin(progress * math.pi) * 10;

    canvas.drawCircle(
      Offset(currentCenterX, dropY - 2 - bounceOffset),
      22, // Radius
      circlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _WaterDropPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.color != color;
  }
}
