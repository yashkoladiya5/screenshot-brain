import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A styled reorderable list wrapper: [children] are reordered by drag,
/// reporting the move through [onReorder] with the standard
/// [ReorderableListView] index convention, over bouncing scroll physics.
///
/// While a row is lifted its proxy gains a Material elevation up to 12, a
/// [dragIndicatorColor] glow (default a 15%-alpha primary) that grows with
/// the drag and a 2% scale-up — the lift is decorative, so reduced motion
/// keeps the row at its natural size. Each child is padded 4 px vertically
/// and keyed by its own key (a [UniqueKey] is supplied when missing).
/// [buildDefaultDragHandles] controls whether platform drag handles are
/// built.
class SbReorderableListWrapper extends StatefulWidget {
  /// The rows to reorder; must not be empty to render a list.
  final List<Widget> children;

  /// Called with the moved row's old and new indices.
  final void Function(int oldIndex, int newIndex) onReorder;

  /// Whether Material drag handles are built automatically; defaults to
  /// true.
  final bool buildDefaultDragHandles;

  /// Color of the lifted row's glow; defaults to a 15%-alpha primary.
  final Color? dragIndicatorColor;

  const SbReorderableListWrapper({
    super.key,
    required this.children,
    required this.onReorder,
    this.buildDefaultDragHandles = true,
    this.dragIndicatorColor,
  });

  @override
  State<SbReorderableListWrapper> createState() => _SbReorderableListWrapperState();
}

class _SbReorderableListWrapperState extends State<SbReorderableListWrapper> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    final dragColor = widget.dragIndicatorColor ?? colorScheme.primary.withValues(alpha: 0.15);

    return ReorderableListView(
      buildDefaultDragHandles: widget.buildDefaultDragHandles,
      physics: const BouncingScrollPhysics(),
      proxyDecorator: (Widget child, int index, Animation<double> animation) {
        final reduceMotion =
            MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        return AnimatedBuilder(
          animation: animation,
          builder: (BuildContext context, Widget? child) {
            final double animValue = Curves.easeInOut.transform(animation.value);
            final double elevation = Tween<double>(begin: 0, end: 12).evaluate(animation);
            
            return Material(
              elevation: elevation,
              color: Colors.transparent,
              shadowColor: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(SBRadius.md),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(SBRadius.md),
                  boxShadow: [
                    BoxShadow(
                      color: dragColor,
                      blurRadius: 10 * animValue,
                      spreadRadius: 2 * animValue,
                    ),
                  ],
                ),
                child: Transform.scale(
                  // The lift/bounce is decorative; reduced motion keeps the
                  // dragged row at its natural size.
                  scale: reduceMotion ? 1.0 : 1.0 + (0.02 * animValue),
                  child: child,
                ),
              ),
            );
          },
          child: child,
        );
      },
      onReorder: widget.onReorder,
      children: widget.children.map((child) {
        // Wrap child to provide margins if needed, or just return child.
        // Assuming children have UniqueKeys as required by ReorderableListView
        return Padding(
          key: child.key ?? UniqueKey(),
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: child,
        );
      }).toList(),
    );
  }
}
