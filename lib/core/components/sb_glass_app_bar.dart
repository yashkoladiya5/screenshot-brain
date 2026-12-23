import 'dart:ui';
import 'package:flutter/material.dart';

class SbGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final Widget? leading;
  final List<Widget>? actions;
  final double blur;
  final double opacity;
  final double height;

  const SbGlassAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.blur = 15.0,
    this.opacity = 0.6,
    this.height = kToolbarHeight,
  });

  double get _safeHeight => height.isFinite && height > 0 ? height : 0.0;

  @override
  Size get preferredSize => Size.fromHeight(_safeHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Account for the system status bar at the top
    final statusBarHeight = MediaQuery.paddingOf(context).top;
    final sigma = blur.isFinite && blur > 0 ? blur : 0.0;
    final alpha = opacity.isFinite ? opacity.clamp(0.0, 1.0) : 0.6;
    final barHeight = _safeHeight;

    return ClipRect(
      // A zero sigma still allocates the expensive backdrop save layer for a
      // no-op blur; render the plain tinted bar instead.
      child: sigma > 0
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: _bar(context, theme, colorScheme, alpha, barHeight, statusBarHeight),
            )
          : _bar(context, theme, colorScheme, alpha, barHeight, statusBarHeight),
    );
  }

  Widget _bar(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    double alpha,
    double barHeight,
    double statusBarHeight,
  ) {
    return Container(
      height: barHeight + statusBarHeight,
      padding: EdgeInsets.only(top: statusBarHeight),
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: alpha),
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
            width: 1.0,
          ),
        ),
      ),
      child: NavigationToolbar(
        leading: leading ?? _buildDefaultLeading(context),
        middle: title != null
            ? Semantics(
                header: true,
                child: DefaultTextStyle(
                  style: (theme.textTheme.titleLarge ?? const TextStyle())
                      .copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                  child: title!,
                ),
              )
            : null,
        trailing: actions != null
            ? Row(mainAxisSize: MainAxisSize.min, children: actions!)
            : null,
        centerMiddle: true,
      ),
    );
  }

  Widget? _buildDefaultLeading(BuildContext context) {
    final ModalRoute<dynamic>? parentRoute = ModalRoute.of(context);
    final bool canPop = parentRoute?.canPop ?? false;
    final bool useCloseButton =
        parentRoute is PageRoute<dynamic> && parentRoute.fullscreenDialog;

    if (canPop) {
      return useCloseButton ? const CloseButton() : const BackButton();
    }
    return null;
  }
}
