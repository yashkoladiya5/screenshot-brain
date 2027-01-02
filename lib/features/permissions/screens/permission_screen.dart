import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../services/permission_service.dart';
import '../../../core/utils/context_extensions.dart';

/// Seam types so the screen can be driven by fakes in tests without ever
/// touching the `permission_handler` plugin. Defaults wire to the real
/// [PermissionService] statics; the service itself is untouched.
typedef GalleryPermissionCheck = Future<GalleryPermissionResult> Function();
typedef GalleryPermissionRequest = Future<GalleryPermissionResult> Function();
typedef GallerySettingsOpener = Future<bool> Function();
typedef PermissionPurposeExplainer =
    String Function(GalleryPermissionStatus status);

/// Gallery-permission onboarding built on the [GalleryPermissionStatus]
/// state machine.
///
/// Contract with the state machine:
/// * First paint only *checks* the current status — it never fires a request,
///   so the system dialog cannot prompt twice on entry.
/// * A user-initiated grant goes through [PermissionService
///   .requestGalleryPermissionDetailed], which itself refuses to re-prompt
///   when the system would not show a dialog (permanent denial/restriction).
/// * After the request (and after returning from system settings) the status
///   is re-checked and the UI re-renders from the fresh state.
class PermissionScreen extends StatefulWidget {
  const PermissionScreen({
    super.key,
    this.checkPermission,
    this.requestPermission,
    this.openSettingsAction,
    this.purposeExplainer,
    this.onPermissionGranted,
  });

  /// Check-only seam (no dialog). Defaults to
  /// `PermissionService.checkGalleryPermission`.
  final GalleryPermissionCheck? checkPermission;

  /// Request seam. Defaults to
  /// `PermissionService.requestGalleryPermissionDetailed`.
  final GalleryPermissionRequest? requestPermission;

  /// Open-app-settings seam. Defaults to `PermissionService.openSettings`.
  final GallerySettingsOpener? openSettingsAction;

  /// Purpose-copy seam. Defaults to
  /// `PermissionService.purposeExplanationFor`.
  final PermissionPurposeExplainer? purposeExplainer;

  /// Navigation seam invoked whenever gallery reading is available.
  /// Defaults to `context.go('/home')`.
  final void Function(BuildContext context)? onPermissionGranted;

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen>
    with SingleTickerProviderStateMixin {
  GalleryPermissionStatus? _status;
  bool _isChecking = true;
  bool _isBusy = false;
  late final AnimationController _animController;
  late final Animation<double> _fadeIn;
  bool _reduceMotion = false;

  GalleryPermissionCheck get _check =>
      widget.checkPermission ?? PermissionService.checkGalleryPermission;
  GalleryPermissionRequest get _request =>
      widget.requestPermission ??
      PermissionService.requestGalleryPermissionDetailed;
  GallerySettingsOpener get _openSettings =>
      widget.openSettingsAction ?? PermissionService.openSettings;
  PermissionPurposeExplainer get _explain =>
      widget.purposeExplainer ?? PermissionService.purposeExplanationFor;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeIn = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    // The intro fade starts in didChangeDependencies so a reduced-motion
    // user sees the permission card at full opacity from the first frame.
    // First paint: CHECK only. Never request here — that is what would
    // double-prompt the system dialog on entry.
    _recheck(navigateWhenReadable: true);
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
    _animController.dispose();
    super.dispose();
  }

  void _navigateOnGranted() {
    final onGranted = widget.onPermissionGranted;
    if (onGranted != null) {
      onGranted(context);
    } else {
      context.go(AppRoutes.home);
    }
  }

  /// Re-reads the status without prompting and repaints. When
  /// [navigateWhenReadable] is true, full access leaves the screen; limited
  /// access still shows the partial-access note so the user can act on it.
  Future<void> _recheck({bool navigateWhenReadable = false}) async {
    GalleryPermissionResult result;
    try {
      result = await _check();
    } catch (error, stack) {
      // A throwing permission channel used to leave the spinner up forever.
      debugPrint('[PermissionScreen] Check failed: $error\n$stack');
      result = const GalleryPermissionResult(GalleryPermissionStatus.denied);
    }
    if (!mounted) return;
    setState(() {
      _status = result.status;
      _isChecking = false;
      _isBusy = false;
    });
    if (result.status == GalleryPermissionStatus.granted &&
        navigateWhenReadable) {
      _navigateOnGranted();
    }
  }

  Future<void> _recheckFromUser({bool navigateWhenReadable = false}) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    await _recheck(navigateWhenReadable: navigateWhenReadable);
  }

  Future<void> _requestPermission() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    GalleryPermissionResult result;
    try {
      result = await _request();
    } catch (error, stack) {
      debugPrint('[PermissionScreen] Request failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _isBusy = false);
      _showFeedback(
        'Could not request photo access. Please try again.',
        isError: true,
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _status = result.status;
      _isChecking = false;
      _isBusy = false;
    });
    if (result.status == GalleryPermissionStatus.granted) {
      _navigateOnGranted();
      return;
    }
    if (!result.canReadPhotos) {
      _showFeedback(_messageFor(result.status));
    }
  }

  /// Settings round-trip: open settings, then re-check on return so the UI
  /// catches up with whatever the user changed manually.
  Future<void> _openSettingsAndRecheck() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    bool opened;
    try {
      opened = await _openSettings();
    } catch (error, stack) {
      // A missing/unregistered settings intent used to escape as an
      // unhandled async error and left the primary button spinning forever.
      debugPrint('[PermissionScreen] Open settings failed: $error\n$stack');
      opened = false;
    }
    if (!mounted) return;
    if (!opened) {
      setState(() => _isBusy = false);
      _showFeedback('Could not open system settings.', isError: true);
      return;
    }
    await _recheck(navigateWhenReadable: true);
  }

  void _showFeedback(String message, {bool isError = false}) {
    if (isError) {
      context.showErrorSnack(message);
    } else {
      context.showSnack(message);
    }
  }

  static String _titleFor(GalleryPermissionStatus status) {
    switch (status) {
      case GalleryPermissionStatus.granted:
        return 'Access Granted';
      case GalleryPermissionStatus.limited:
        return 'Limited Photo Access';
      case GalleryPermissionStatus.denied:
      case GalleryPermissionStatus.unsupported:
        return 'Access Your Screenshots';
      case GalleryPermissionStatus.permanentlyDenied:
        return 'Permission Required';
      case GalleryPermissionStatus.restricted:
        return 'Access Restricted';
    }
  }

  static String _messageFor(GalleryPermissionStatus status) {
    switch (status) {
      case GalleryPermissionStatus.limited:
        return 'You selected only some photos. You can change that in '
            'settings to scan everything.';
      case GalleryPermissionStatus.permanentlyDenied:
        return 'Permission is permanently denied. Enable photo access in '
            'system settings.';
      case GalleryPermissionStatus.restricted:
        return 'Access is restricted by a system policy and cannot be '
            'changed from the app.';
      case GalleryPermissionStatus.granted:
        return 'Access is granted. You can continue to your library.';
      case GalleryPermissionStatus.denied:
      case GalleryPermissionStatus.unsupported:
        return 'Access is still denied. You can try again.';
    }
  }

  /// Primary action label implied by the current state machine.
  String get _primaryLabel {
    switch (_status) {
      case GalleryPermissionStatus.granted:
        // Access already exists: the only sane action is to continue.
        // Falling through to 'Grant Access' here is what would re-fire the
        // request seam while already granted (double prompt).
        return 'Continue';
      case GalleryPermissionStatus.limited:
        return 'Continue with Limited Access';
      case GalleryPermissionStatus.permanentlyDenied:
        return 'Open Settings';
      case GalleryPermissionStatus.restricted:
        return 'Re-check Access';
      default:
        return 'Grant Access';
    }
  }

  Future<void> _onPrimaryPressed() {
    switch (_status) {
      case GalleryPermissionStatus.granted:
        // Already readable: re-navigate instead of re-running the request
        // seam — the screen must never prompt again in this state.
        _navigateOnGranted();
        return Future.value();
      case GalleryPermissionStatus.limited:
        _navigateOnGranted();
        return Future.value();
      case GalleryPermissionStatus.permanentlyDenied:
        return _openSettingsAndRecheck();
      case GalleryPermissionStatus.restricted:
        return _recheckFromUser(navigateWhenReadable: true);
      default:
        // denied / unsupported: the only states where a system dialog exists.
        return _requestPermission();
    }
  }

  bool get _showSecondarySettings {
    final status = _status;
    return status != null &&
        status != GalleryPermissionStatus.restricted &&
        status != GalleryPermissionStatus.permanentlyDenied &&
        status != GalleryPermissionStatus.granted;
  }

  /// A denied/restricted user can still open the app: the library renders
  /// its empty state and Settings offers a way back to this screen.
  bool get _canContinueWithoutAccess {
    final status = _status;
    return status == GalleryPermissionStatus.denied ||
        status == GalleryPermissionStatus.permanentlyDenied ||
        status == GalleryPermissionStatus.restricted ||
        status == GalleryPermissionStatus.unsupported;
  }

  IconData get _icon {
    final status = _status;
    if (status == null) return Icons.photo_library_outlined;
    switch (status) {
      case GalleryPermissionStatus.permanentlyDenied:
      case GalleryPermissionStatus.restricted:
        return Icons.lock_outline_rounded;
      case GalleryPermissionStatus.limited:
        return Icons.photo_library_outlined;
      case GalleryPermissionStatus.granted:
        return Icons.check_circle_outline_rounded;
      default:
        return Icons.photo_library_outlined;
    }
  }

  /// Short status pill shown under the title so the user can tell a fresh
  /// denial apart from a permanent one without reading the body copy.
  String? get _statusBadge {
    switch (_status) {
      case GalleryPermissionStatus.granted:
        return 'Granted';
      case GalleryPermissionStatus.limited:
        return 'Limited';
      case GalleryPermissionStatus.permanentlyDenied:
        return 'Blocked';
      case GalleryPermissionStatus.restricted:
        return 'Restricted';
      case GalleryPermissionStatus.denied:
      case GalleryPermissionStatus.unsupported:
      case null:
        return null;
    }
  }

  Color _badgeColor(ColorScheme scheme) {
    switch (_status) {
      case GalleryPermissionStatus.granted:
      case GalleryPermissionStatus.limited:
        return scheme.primary;
      case GalleryPermissionStatus.permanentlyDenied:
      case GalleryPermissionStatus.restricted:
        return scheme.error;
      default:
        return scheme.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeIn,
          child: _isChecking
              ? const LoadingWidget(message: 'Checking photo access...')
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(SBSpacing.xxxl),
                  child: Column(
                    children: [
                      const SizedBox(height: SBSpacing.xl),
                      Container(
                        padding: const EdgeInsets.all(SBSpacing.xxl),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.1,
                          ),
                          borderRadius: BorderRadius.circular(SBRadius.xxl),
                          border: Border.all(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.2,
                            ),
                          ),
                        ),
                        child: Icon(
                          _icon,
                          key: const Key('permissionIcon'),
                          size: 64,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: SBSpacing.xxl),
                      Text(
                        _titleFor(_status ?? GalleryPermissionStatus.denied),
                        key: const Key('permissionTitle'),
                        style: theme.textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.3),
                      ),
                      if (_statusBadge != null) ...[
                        const SizedBox(height: SBSpacing.sm),
                        Container(
                          key: const Key('permissionStatusBadge'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: SBSpacing.sm,
                            vertical: SBSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: _badgeColor(
                              theme.colorScheme,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(SBRadius.full),
                          ),
                          child: Text(
                            _statusBadge!,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: _badgeColor(theme.colorScheme),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: SBSpacing.md),
                      // The purpose copy changes when the status is
                      // re-checked (e.g. returning from Settings); announcing
                      // it as a live region tells screen-reader users the
                      // outcome without re-exploring the screen.
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _explain(_status ?? GalleryPermissionStatus.denied),
                          key: const Key('permissionPurpose'),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: SBSpacing.xxl),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: const Key('permissionPrimaryButton'),
                          onPressed: _isBusy ? null : _onPrimaryPressed,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: SBSpacing.lg,
                            ),
                          ),
                          child: _isBusy
                              ? SizedBox(
                                  width: SBSizes.iconMd,
                                  height: SBSizes.iconMd,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: theme.colorScheme.onPrimary,
                                  ),
                                )
                              : Text(
                                  _primaryLabel,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: theme.colorScheme.onPrimary,
                                  ),
                                ),
                        ),
                      ),
                      if ((_status ?? GalleryPermissionStatus.denied)
                          .nextStepHint
                          .isNotEmpty) ...[
                        const SizedBox(height: SBSpacing.sm),
                        Text(
                          (_status ?? GalleryPermissionStatus.denied)
                              .nextStepHint,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (_status == GalleryPermissionStatus.granted) ...[
                        const SizedBox(height: SBSpacing.sm),
                        TextButton.icon(
                          key: const Key('permissionRecheck'),
                          onPressed: _isBusy ? null : _recheckFromUser,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Re-check access'),
                        ),
                      ],
                      if (_showSecondarySettings) ...[
                        const SizedBox(height: SBSpacing.md),
                        TextButton.icon(
                          key: const Key('permissionOpenSettings'),
                          onPressed: _isBusy ? null : _openSettingsAndRecheck,
                          icon: const Icon(Icons.settings_outlined),
                          label: const Text('Open Settings'),
                        ),
                      ],
                      if (_canContinueWithoutAccess) ...[
                        const SizedBox(height: SBSpacing.sm),
                        TextButton(
                          key: const Key('permissionSkip'),
                          onPressed: _isBusy ? null : _navigateOnGranted,
                          child: const Text('Continue without scanning'),
                        ),
                        const SizedBox(height: SBSpacing.xxs),
                        Text(
                          'You can grant access later from Settings.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
