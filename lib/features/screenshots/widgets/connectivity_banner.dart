import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/tokens.dart';
import '../../../core/router/app_router.dart';
import '../../../services/connectivity_service.dart';
import '../../settings/providers/settings_provider.dart';

/// Warns when the current connection would hold scanning back.
///
/// Offline always matters; mobile data only matters while the "OCR on Wi-Fi
/// only" preference is on, which is the exact rule the scan notifier uses.
/// Renders nothing while the first connectivity check is in flight so the
/// grid does not jump on every launch.
class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(onlineStateProvider).valueOrNull;
    final onWifi = ref.watch(wifiStateProvider).valueOrNull;
    if (online == null) return const SizedBox.shrink();

    final severity = connectionSeverity(onWifi: onWifi, online: online);
    final wifiOnly = ref.watch(settingsProvider).ocrOnWifiOnly;
    final visible =
        severity == ConnectionSeverity.offline ||
        (severity == ConnectionSeverity.metered && wifiOnly);
    if (!visible) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final offline = severity == ConnectionSeverity.offline;
    final background = offline
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.tertiaryContainer;
    final foreground = offline
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onTertiaryContainer;
    final message = offline
        ? 'You are offline. Scans will resume when the connection returns.'
        : 'Mobile data: OCR is paused by the Wi-Fi-only setting.';

    return Container(
      key: const Key('connectivityBanner'),
      margin: const EdgeInsets.fromLTRB(
        SBSpacing.lg,
        SBSpacing.sm,
        SBSpacing.lg,
        0,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: SBSpacing.md,
        vertical: SBSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SBRadius.md),
      ),
      child: Row(
        children: [
          Icon(
            offline
                ? Icons.wifi_off_rounded
                : Icons.signal_cellular_alt_rounded,
            size: SBSizes.iconSm,
            color: foreground,
          ),
          const SizedBox(width: SBSpacing.sm),
          Expanded(
            // The warning appears/disappears with connectivity; without a
            // live region a screen reader never hears the state change.
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: theme.textTheme.labelSmall?.copyWith(color: foreground),
                // A 2x scale factor wrapped the sentence to three lines and
                // squeezed the settings button off narrow phones; the clamp
                // keeps the banner one or two lines like the rest of the
                // state-widget family.
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.3),
              ),
            ),
          ),
          IconButton(
            key: const Key('connectivityBannerSettings'),
            tooltip: 'Open settings',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(
              minWidth: SBSizes.minTouchTarget,
              minHeight: SBSizes.minTouchTarget,
            ),
            icon: Icon(
              Icons.settings_outlined,
              size: SBSizes.iconSm,
              color: foreground,
            ),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
    );
  }
}
