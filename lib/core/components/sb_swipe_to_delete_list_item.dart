import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A swipe-to-delete list row: dragging [child] from end to start reveals
/// an error-colored background with [deleteIcon] and [deleteText]; a full
/// swipe collapses the row (it renders nothing afterwards) and invokes
/// [onDelete] once.
///
/// Only end-to-start swipes dismiss. The row itself is a rounded surface
/// panel with a 1 px outline, soft shadow and [SBRadius.md] corners. Supply
/// [dismissibleKey] (a stable row id) when the row lives in a list so a
/// rebuild cannot reset an in-flight swipe; other it falls back to the widget
/// key and finally the child's identity.
class SbSwipeToDeleteListItem extends StatefulWidget {
  /// The row's foreground content.
  final Widget child;

  /// Called after the row is dismissed.
  final VoidCallback onDelete;

  /// Label shown on the delete background; defaults to "Delete".
  final String deleteText;

  /// Icon shown above the label; defaults to a delete outline.
  final IconData deleteIcon;

  /// Key handed to the underlying [Dismissible]; pass the row id when the
  /// item is in a list so a rebuild cannot reset an in-flight swipe.
  final Key? dismissibleKey;

  const SbSwipeToDeleteListItem({
    super.key,
    required this.child,
    required this.onDelete,
    this.deleteText = 'Delete',
    this.deleteIcon = Icons.delete_outline_rounded,
    this.dismissibleKey,
  });

  @override
  State<SbSwipeToDeleteListItem> createState() =>
      _SbSwipeToDeleteListItemState();
}

class _SbSwipeToDeleteListItemState extends State<SbSwipeToDeleteListItem> {
  bool _isDismissed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_isDismissed) {
      return const SizedBox.shrink();
    }

    return Dismissible(
      key: widget.dismissibleKey ?? widget.key ?? ObjectKey(widget.child),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) {
        setState(() {
          _isDismissed = true;
        });
        widget.onDelete();
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: SBSpacing.xl),
        decoration: BoxDecoration(
          color: colorScheme.error,
          borderRadius: BorderRadius.circular(SBRadius.md),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.deleteIcon, color: colorScheme.onError, size: 28),
            const SizedBox(height: 4),
            Text(
              widget.deleteText,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onError,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(SBRadius.md),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: widget.child,
      ),
    );
  }
}
