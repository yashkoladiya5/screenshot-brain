import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../services/permission_service.dart';
import '../../../core/design/tokens.dart';
import '../../../core/router/app_router.dart';

/// The startup splash: a centered brand mark (a tinted rounded square with
/// an auto-awesome icon), the "Screenshot Brain" headline (clamped to a 1.3
/// text scale) and subtitle, and a small circular progress indicator.
///
/// The content fades and scales in over 800 ms (instant under reduced
/// motion), while a 2-second timer checks the gallery permission and routes
/// to [AppRoutes.home] or [AppRoutes.permissions]; a failed permission check
/// is logged and treated as not granted so the splash never stalls. The
/// timer is cancelled on dispose and navigation is guarded against firing
/// twice, and the spinner is announced as "Loading Screenshot Brain".
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _splashDelay = Duration(seconds: 2);
  static const _logoSize = 88.0;
  static const _logoIconSize = 40.0;
  static const _spinnerSize = 24.0;

  late AnimationController _animController;
  late Animation<double> _fadeIn;
  late Animation<double> _scale;
  Timer? _navigationTimer;
  bool _navigated = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeIn = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _scale = Tween<double>(
      begin: 0.85,
      end: 1,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    // The intro animation starts in didChangeDependencies so reduced-motion
    // users get the fully composed splash immediately instead of a fade.
    // Cancelable timer instead of Future.delayed: disposed with the widget so
    // no pending Timer outlives the screen (or a widget test that tears it
    // down before the delay elapses).
    _navigationTimer = Timer(_splashDelay, _navigate);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _animController
        ..stop()
        ..value = 1;
    } else if (!_animController.isAnimating && _animController.value == 0) {
      _animController.forward();
    }
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _navigationTimer = null;
    _animController.dispose();
    super.dispose();
  }

  Future<void> _navigate() async {
    // Guard against a double navigation if the timer fires while a rebuild is
    // already routing (e.g. hot reload re-running initState).
    if (_navigated) return;
    _navigated = true;
    bool hasPermission;
    try {
      hasPermission = await PermissionService.hasGalleryPermission();
    } catch (error) {
      // A plugin failure (permission channel not implemented, ROM bug) used to
      // escape into the zone, so the splash never navigated: the user saw the
      // spinner for the rest of the session. Treat "unknown" as not granted
      // and let the permissions screen re-ask.
      debugPrint('[Splash] Permission check failed: $error');
      hasPermission = false;
    }
    if (!mounted) return;
    // Route through the shared constants: the hardcoded strings here were a
    // second source of truth for paths the router already owns.
    context.go(hasPermission ? AppRoutes.home : AppRoutes.permissions);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // The splash is the first thing a large-scale user sees; an unclamped
    // 2x headline pushes the spinner off a small screen. Same clamp family
    // as SbSectionHeader/SbCardHeader.
    final textScaler = MediaQuery.textScalerOf(context);
    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: _fadeIn,
          child: ScaleTransition(
            scale: _scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  key: const Key('splashLogo'),
                  width: _logoSize,
                  height: _logoSize,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(SBRadius.xxl),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: scheme.primary,
                    size: _logoIconSize,
                  ),
                ),
                const SizedBox(height: SBSpacing.xxl),
                Semantics(
                  header: true,
                  child: Text(
                    'Screenshot Brain',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: scheme.onSurface,
                      letterSpacing: -0.5,
                    ),
                    textScaler: textScaler.clamp(maxScaleFactor: 1.3),
                  ),
                ),
                const SizedBox(height: SBSpacing.sm),
                Text(
                  'Your intelligent screenshot assistant',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                  textScaler: textScaler.clamp(maxScaleFactor: 1.2),
                ),
                const SizedBox(height: SBSpacing.massive),
                SizedBox(
                  width: _spinnerSize,
                  height: _spinnerSize,
                  child: CircularProgressIndicator(
                    key: const Key('splashProgress'),
                    strokeWidth: 2.5,
                    color: scheme.primary,
                    semanticsLabel: 'Loading Screenshot Brain',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
