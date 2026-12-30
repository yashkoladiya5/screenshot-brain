import 'dart:ui';
import 'package:flutter/material.dart';

/// A frosted-glass app bar sized through [PreferredSizeWidget]: a centered
/// [title] (styled titleLarge, w600, on-surface, announced as a header),
/// optional [leading] and [actions], sitting on a surface tint at [opacity]
/// with a bottom hairline border over a [blur]-sigma backdrop blur.
///
/// The bar adds the top status-bar padding automatically and skips the
/// backdrop blur when [blur] is zero or non-finite. A default leading
/// appears when the route can pop — a [BackButton], or a [CloseButton] for
/// full-screen dialogs. [height] defaults to the toolbar height and a
/// non-finite or non-positive value renders as zero.
class SbGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Widget shown centered in the bar; null leaves it empty.
  final Widget? title;

  /// Widget shown at the leading edge; defaults to a back/close button when
  /// the route can pop.
  final Widget? leading;

  /// Widgets laid out at the trailing edge.
  final List<Widget>? actions;

  /// Backdrop blur strength in sigma; defaults to 15, zero disables it.
  final double blur;

  /// Tint opacity from 0 to 1; defaults to 0.6.
  final double opacity;

  /// Toolbar height excluding the status bar; defaults to the toolbar
  /// height.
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
