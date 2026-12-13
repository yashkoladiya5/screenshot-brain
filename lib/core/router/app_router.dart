import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/splash/screens/splash_screen.dart';
import '../../features/permissions/screens/permission_screen.dart';
import '../../features/home/screens/home_dashboard_screen.dart';
import '../../features/screenshots/screens/screenshot_list_screen.dart';
import '../../features/screenshots/screens/screenshot_detail_screen.dart';
import '../../features/screenshots/screens/screenshot_viewer_screen.dart';
import '../../features/search/screens/search_screen.dart';
import '../../features/categories/screens/categories_screen.dart';
import '../../features/categories/screens/category_screenshots_screen.dart';
import '../../features/expenses/screens/expense_dashboard_screen.dart';
import '../../features/settings/screens/settings_screen.dart';

/// Mirrors every imperative/declarative navigation event to the debug console
/// so route changes are traceable without enabling the noisy global
/// `debugLogDiagnostics` dump in release profiles.
class _AppNavigationLogObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _log('push ${_of(route)} (from ${_of(previousRoute)})');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _log('pop ${_of(route)} (back to ${_of(previousRoute)})');
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _log('replace ${_of(oldRoute)} → ${_of(newRoute)}');
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _log('remove ${_of(route)}');
  }

  static String _of(Route<dynamic>? route) =>
      route?.settings.name ?? route?.settings.arguments?.toString() ?? 'anon';

  static void _log(String message) {
    if (kDebugMode) {
      debugPrint('[app_router nav] $message');
    }
  }
}

/// Canonical route paths. Screens and widgets should navigate through these
/// constants (and the helpers on [AppRouter]) instead of re-typing string
/// literals, so a path change is a single edit and typos fail at compile time.
class AppRoutes {
  AppRoutes._();

  static const splash = '/';
  static const permissions = '/permissions';
  static const home = '/home';
  static const screenshots = '/screenshots';
  static const search = '/search';
  static const categories = '/categories';
  static const expenses = '/expenses';
  static const settings = '/settings';

  /// Detail route for a screenshot id.
  static String screenshotDetail(String id) => '$screenshots/$id';

  /// Full-screen viewer for a screenshot id, optionally scoped to a category.
  static String viewer(String id, {String? category}) {
    final base = '/viewer/$id';
    if (category == null || category.isEmpty) return base;
    return '$base?category=${Uri.encodeQueryComponent(category)}';
  }

  /// Screenshot list filtered to a category name.
  static String category(String name) =>
      '$categories/${Uri.encodeComponent(name)}';

  /// True when [location] is one of the top-level tab destinations, which the
  /// bottom navigation highlights and the back stack treats as roots.
  static bool isTabRoute(String location) {
    final path = Uri.tryParse(location)?.path ?? location;
    return path == home ||
        path == screenshots ||
        path == search ||
        path == categories ||
        path == expenses;
  }

  /// The tab path that contains [location], or null for routes outside the
  /// tab shell (viewer, detail, settings, splash). Lets the nav bar keep the
  /// right tab selected on deep-linked screens.
  static String? tabFor(String location) {
    final uri = Uri.tryParse(location);
    final path = uri?.path ?? location;
    if (isTabRoute(path)) return path;
    if (path.startsWith('/viewer/')) {
      // A viewer opened from a category keeps the Categories tab lit;
      // otherwise it belongs to the screenshot library.
      return uri?.queryParameters['category'] == null
          ? screenshots
          : categories;
    }
    if (path.startsWith('$screenshots/')) return screenshots;
    if (path.startsWith('$categories/')) return categories;
    return null;
  }
}

class AppRouter {
  AppRouter._();

  static final router = GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: kDebugMode,
    observers: [_AppNavigationLogObserver()],
    // Unknown locations must land on home, never on go_router's blank
    // default error page. (go_router allows only one exception hook, so the
    // error is surfaced from within this builder rather than onException.)
    errorBuilder: (context, state) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception:
              state.error ??
              StateError('GoRouter could not resolve "${state.uri}"'),
          library: 'router',
          silent: true,
        ),
      );
      return const HomeDashboardScreen();
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: AppRoutes.permissions,
        builder: (_, _) => const PermissionScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const HomeDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.screenshots,
        builder: (_, _) => const ScreenshotListScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.screenshots}/:id',
        builder: (_, state) =>
            ScreenshotDetailScreen(screenshotId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/viewer/:id',
        builder: (_, state) => ScreenshotViewerScreen(
          screenshotId: state.pathParameters['id']!,
          categoryName: state.uri.queryParameters['category'],
        ),
      ),
      GoRoute(
        path: AppRoutes.search,
        builder: (context, state) =>
            SearchScreen(initialQuery: state.uri.queryParameters['q']),
      ),
      GoRoute(
        path: '${AppRoutes.categories}/:name',
        builder: (_, state) => CategoryScreenshotsScreen(
          categoryName: state.pathParameters['name']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.categories,
        builder: (_, _) => const CategoriesScreen(),
      ),
      GoRoute(
        path: AppRoutes.expenses,
        builder: (_, _) => const ExpenseDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
    ],
  );

  /// Pushes [location], ignoring the request when it is already the current
  /// location — prevents duplicate screens from double taps.
  static void push(BuildContext context, String location) {
    if (GoRouterState.of(context).uri.toString() == location) return;
    context.push(location);
  }

  /// Replaces the current location, ignoring a no-op replacement.
  static void replace(BuildContext context, String location) {
    if (GoRouterState.of(context).uri.toString() == location) return;
    context.pushReplacement(location);
  }

  /// Pops when possible, otherwise falls back to [fallback] (home by
  /// default) so a deep-linked screen never leaves the user on a blank stack.
  static void popOrGoHome(
    BuildContext context, {
    String fallback = AppRoutes.home,
  }) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      context.go(fallback);
    }
  }

  /// Switches to a top-level tab path, replacing the stack when the current
  /// route is not itself a tab (e.g. from the detail screen back to the list)
  /// so the back button never returns to a stale tab.
  static void goToTab(BuildContext context, String tab) {
    final current = GoRouterState.of(context).uri.path;
    if (current == tab) return;
    if (AppRoutes.isTabRoute(current)) {
      context.go(tab);
    } else {
      context.pushReplacement(tab);
    }
  }
}
