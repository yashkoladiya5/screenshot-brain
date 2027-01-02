import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/database_diagnostics_provider.dart';
import '../providers/settings_provider.dart';
import '../../screenshots/providers/screenshot_provider.dart';
import '../../../core/design/tokens.dart';
import '../../../core/router/app_router.dart';
import '../../../core/components/sb_card.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../services/connectivity_service.dart';
import '../../home/providers/home_provider.dart';

/// The settings route: scanning toggles (auto-scan, Wi-Fi-only OCR, the
/// interval picker), appearance (theme mode, sort order), library
/// maintenance (missing-file cleanup and two-step clear) and a diagnostics
/// section showing database state and connectivity.
///
/// Every control writes through [settingsProvider] so changes persist and
/// take effect immediately; the live scan/diagnostics state disables actions
/// while a scan is running.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _maintenanceBusy = false;

  Future<void> _runMaintenance(Future<void> Function() action) async {
    if (_maintenanceBusy) return;
    setState(() => _maintenanceBusy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _maintenanceBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sb = context.sb;
    final settings = ref.watch(settingsProvider);
    final isScanning = ref.watch(scanningProvider);
    final diagnostics = ref.watch(databaseDiagnosticsProvider);
    final pending =
        ref.watch(homeStatsProvider).valueOrNull?.unprocessedCount ?? 0;
    final online = ref.watch(onlineStateProvider).valueOrNull;
    final onWifi = ref.watch(wifiStateProvider).valueOrNull;
    final connection = online == null
        ? 'Checking connection...'
        : connectivityLabel(onWifi: onWifi, online: online);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(SBSpacing.lg),
        children: [
          _Section(title: 'Scanning'),
          SbCard(
            child: Column(
              children: [
                _SettingSwitch(
                  key: const Key('autoScanSwitch'),
                  icon: Icons.sync_rounded,
                  title: 'Auto-scan screenshots',
                  subtitle: settings.autoScanEnabled
                      ? 'New screenshots are picked up ${settings.scanIntervalLabel.toLowerCase()}'
                      : 'Automatically scan for new screenshots',
                  value: settings.autoScanEnabled,
                  onChanged: (_) =>
                      ref.read(settingsProvider.notifier).toggleAutoScan(),
                ),
                const Divider(height: 1, indent: 52),
                _SettingSwitch(
                  icon: Icons.wifi_rounded,
                  title: 'OCR on Wi-Fi only',
                  subtitle: 'Process OCR only when connected to Wi-Fi',
                  value: settings.ocrOnWifiOnly,
                  onChanged: (_) =>
                      ref.read(settingsProvider.notifier).toggleOcrWifiOnly(),
                ),
                if (settings.ocrOnWifiOnly) ...[
                  const Divider(height: 1, indent: 52),
                  _SettingTile(
                    key: const Key('settingsConnectionTile'),
                    icon: Icons.lan_rounded,
                    title: 'Connection',
                    subtitle: connection,
                  ),
                ],
                const Divider(height: 1, indent: 52),
                _SettingTile(
                  key: const Key('scanIntervalTile'),
                  icon: Icons.timer_rounded,
                  title: 'Scan Interval',
                  subtitle: settings.isAutoScanEffective
                      ? settings.scanIntervalLabel
                      : '${settings.scanIntervalLabel} (auto-scan off)',
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: sb.textTertiary,
                    size: SBSizes.iconMd,
                  ),
                  onTap: () => _showIntervalPicker(
                    context,
                    ref,
                    settings.scanIntervalHours,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: SBSpacing.xxl),
          _Section(title: 'Appearance'),
          SbCard(
            child: RadioGroup<ThemeMode>(
              groupValue: settings.themeMode,
              onChanged: (mode) {
                if (mode != null) {
                  ref.read(settingsProvider.notifier).setThemeMode(mode);
                }
              },
              child: Column(
                children: [
                  _ThemeOption(
                    value: ThemeMode.system,
                    icon: Icons.brightness_auto_rounded,
                    title: 'System default',
                    subtitle: 'Follow the device theme',
                  ),
                  const Divider(height: 1, indent: 52),
                  _ThemeOption(
                    value: ThemeMode.light,
                    icon: Icons.light_mode_rounded,
                    title: 'Light',
                    subtitle: 'Always use the light theme',
                  ),
                  const Divider(height: 1, indent: 52),
                  _ThemeOption(
                    value: ThemeMode.dark,
                    icon: Icons.dark_mode_rounded,
                    title: 'Dark',
                    subtitle: 'Always use the dark theme',
                  ),
                ],
              ),
            ),
          ),

          if (settings.isCustomized) ...[
            const SizedBox(height: SBSpacing.md),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('resetSettings'),
                onPressed: _maintenanceBusy
                    ? null
                    : () => _runMaintenance(() => _confirmReset(context, ref)),
                icon: const Icon(
                  Icons.restart_alt_rounded,
                  size: SBSizes.iconSm,
                ),
                label: const Text('Reset to defaults'),
              ),
            ),
          ],

          const SizedBox(height: SBSpacing.xxl),
          _Section(title: 'About'),
          SbCard(
            child: Column(
              children: [
                _SettingTile(
                  icon: Icons.info_outline_rounded,
                  title: 'Version',
                  subtitle: '1.0.0',
                ),
                const Divider(height: 1, indent: 52),
                _SettingTile(
                  key: const Key('settingsLicensesTile'),
                  icon: Icons.article_rounded,
                  title: 'Open source licenses',
                  subtitle: 'Libraries used by Screenshot Brain',
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Screenshot Brain',
                    applicationVersion: '1.0.0',
                  ),
                ),
                const Divider(height: SBSpacing.xxl),
                _SettingTile(
                  key: const Key('settingsPermissionsTile'),
                  icon: Icons.security_rounded,
                  title: 'App permissions',
                  subtitle: 'Review gallery access',
                  onTap: () => context.push(AppRoutes.permissions),
                ),
                const Divider(height: SBSpacing.xxl),
                _SettingTile(
                  icon: Icons.storage_rounded,
                  title: 'Database',
                  // Real row counts when the store is open; the static
                  // "Isar Local Database" copy never told the user whether
                  // the database had even initialized.
                  subtitle: diagnostics.when(
                    data: (value) => value.label,
                    loading: () => 'Reading database status...',
                    error: (_, _) => 'Could not read database status',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: const Key('copyDatabaseDiagnostics'),
                        tooltip: 'Copy database status',
                        icon: const Icon(Icons.copy_all_rounded),
                        onPressed: () =>
                            _copyDiagnostics(context, diagnostics.valueOrNull),
                      ),
                      IconButton(
                        key: const Key('refreshDatabaseDiagnostics'),
                        tooltip: 'Refresh database status',
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: () =>
                            ref.invalidate(databaseDiagnosticsProvider),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: SBSpacing.xxl),
          _Section(title: 'Data'),
          SbCard(
            child: Column(
              children: [
                _SettingTile(
                  key: const Key('settingsRescanTile'),
                  icon: Icons.refresh_rounded,
                  title: 'Rescan All Screenshots',
                  subtitle: isScanning
                      ? 'A scan is already running'
                      : pending > 0
                      ? 'Look for screenshots · $pending pending'
                      : 'Look for screenshots missing from the library',
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: sb.textTertiary,
                    size: SBSizes.iconMd,
                  ),
                  // Same re-entrancy guard the library FAB uses: two overlapping
                  // passes would double the OCR load and fight over the same rows.
                  onTap: isScanning ? null : () => _confirmRescan(context, ref),
                ),
                const Divider(height: 1, indent: 52),
                _SettingTile(
                  key: const Key('cleanupMissingFiles'),
                  icon: Icons.cleaning_services_rounded,
                  title: 'Remove Missing Screenshots',
                  subtitle:
                      'Drop entries whose files were deleted outside the app',
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: sb.textTertiary,
                    size: SBSizes.iconMd,
                  ),
                  onTap: isScanning || _maintenanceBusy
                      ? null
                      : () => _runMaintenance(
                          () => _confirmCleanup(context, ref),
                        ),
                ),
                const Divider(height: 1, indent: 52),
                _SettingTile(
                  key: const Key('clearRecentSearchesTile'),
                  icon: Icons.history_rounded,
                  title: 'Clear Recent Searches',
                  subtitle: settings.recentSearches.isEmpty
                      ? 'No recent searches'
                      : '${settings.recentSearches.length} saved',
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: sb.textTertiary,
                    size: SBSizes.iconMd,
                  ),
                  onTap: settings.recentSearches.isEmpty
                      ? null
                      : () {
                          ref
                              .read(settingsProvider.notifier)
                              .setRecentSearches(const []);
                          context.showSnack('Recent searches cleared.');
                        },
                ),
                const Divider(height: 1, indent: 52),
                _SettingTile(
                  key: const Key('clearLibrary'),
                  icon: Icons.delete_forever_rounded,
                  title: 'Clear Library',
                  subtitle: 'Delete every screenshot and expense from the app',
                  iconColor: Theme.of(context).colorScheme.error,
                  titleColor: Theme.of(context).colorScheme.error,
                  onTap: isScanning || _maintenanceBusy
                      ? null
                      : () => _runMaintenance(
                          () => _confirmClearLibrary(context, ref),
                        ),
                ),
              ],
            ),
          ),

          const SizedBox(height: SBSpacing.xxxl),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Settings?'),
        content: const Text(
          'Scanning and appearance options return to their defaults. Your '
          'screenshots and expenses are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirmResetSettings'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    ref.read(settingsProvider.notifier).resetToDefaults();
    context.showSnack('Settings restored to defaults.');
  }

  Future<void> _confirmCleanup(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Missing Screenshots?'),
        content: const Text(
          'Entries whose image files no longer exist will be removed from the '
          'library, along with any expenses extracted from them. This cannot '
          'be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirmCleanup'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Remove',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final removed = await ref.read(cleanupMissingFilesProvider)();
      if (!context.mounted) return;
      context.showSnack(
        removed == 0
            ? 'No missing screenshots were found.'
            : 'Removed $removed missing screenshot'
                  '${removed == 1 ? '' : 's'}.',
      );
    } catch (error, stack) {
      debugPrint('[Settings] Cleanup failed: $error\n$stack');
      if (!context.mounted) return;
      context.showErrorSnack('Could not clean up missing screenshots.');
    }
  }

  Future<void> _confirmClearLibrary(BuildContext context, WidgetRef ref) async {
    final first = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Library?'),
        content: const Text(
          'This removes every screenshot entry and every extracted expense '
          'from the app. Your original screenshot files are not touched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('clearLibraryStepOne'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Continue',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (first != true || !context.mounted) return;

    final second = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Everything?'),
        content: const Text(
          'This cannot be undone. You will need to run a scan again to '
          'rebuild the library.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep My Data'),
          ),
          FilledButton(
            key: const Key('clearLibraryConfirm'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear Library'),
          ),
        ],
      ),
    );
    if (second != true || !context.mounted) return;

    try {
      await ref.read(clearLibraryProvider)();
      if (!context.mounted) return;
      context.showSnack('Library cleared.');
    } catch (error, stack) {
      debugPrint('[Settings] Clear library failed: $error\n$stack');
      if (!context.mounted) return;
      context.showErrorSnack('Could not clear the library.');
    }
  }

  void _showIntervalPicker(BuildContext context, WidgetRef ref, int current) {
    // Keep a restored non-preset value (e.g. 3 hours) selectable instead of
    // opening a dialog where no option is marked as the current choice.
    final options = <int>{1, 6, 12, 24, 48, 72, 168, current}.toList()..sort();
    String optionLabel(int hours) => switch (hours) {
      1 => 'Hourly',
      168 => 'Weekly',
      _ => '$hours hours',
    };
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Scan Interval'),
        content: SingleChildScrollView(
          child: RadioGroup<int>(
            groupValue: current,
            onChanged: (value) {
              if (value != null) {
                ref.read(settingsProvider.notifier).setScanInterval(value);
                Navigator.pop(ctx);
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final hours in options)
                  RadioListTile<int>(
                    key: Key('scanInterval_$hours'),
                    title: Text(optionLabel(hours)),
                    subtitle: hours == 24 ? const Text('Recommended') : null,
                    value: hours,
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRescan(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rescan All?'),
        content: const Text(
          'This will scan your gallery again and import any screenshot that '
          'is not in your library yet. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirmRescan'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Rescan',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    // The scan is fire-and-forget on purpose: it publishes its own progress
    // through scanningProvider, and awaiting it here would keep the settings
    // screen blocked on a pass that can run for minutes.
    ref.read(scanScreenshotsProvider.notifier).scan();
  }

  Future<void> _copyDiagnostics(
    BuildContext context,
    DatabaseDiagnostics? diagnostics,
  ) async {
    final text =
        'Screenshot Brain · ${diagnostics?.label ?? 'Database status unavailable'}';
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      context.showSnack('Database status copied.');
    } catch (error, stack) {
      debugPrint('[Settings] Copy diagnostics failed: $error\n$stack');
      if (!context.mounted) return;
      context.showErrorSnack('Could not copy the database status.');
    }
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: SBSpacing.md),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            color: context.sb.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Radio row for the theme-mode selection. Relies on the ancestor
/// [RadioGroup] for group value + change handling (Flutter >= 3.32).
class _ThemeOption extends StatelessWidget {
  final ThemeMode value;
  final IconData icon;
  final String title;
  final String subtitle;

  const _ThemeOption({
    required this.value,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return RadioListTile<ThemeMode>(
      value: value,
      title: Text(title),
      subtitle: Text(subtitle),
      secondary: Icon(icon, size: SBSizes.iconMd),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingSwitch({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Merge the title, subtitle and switch into one semantics node: without
    // this a screen reader announced the text and then an unlabelled switch
    // as two unrelated stops.
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SBSpacing.sm,
          vertical: SBSpacing.xs,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(SBSpacing.sm),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(SBRadius.sm),
              ),
              child: Icon(
                icon,
                size: SBSizes.iconMd,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: SBSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: SBSpacing.xxs),
                  Text(subtitle, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? titleColor;

  const _SettingTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      button: onTap != null,
      enabled: onTap != null,
      label: subtitle.trim().isEmpty ? title : '$title. $subtitle',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SBRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SBSpacing.sm,
            vertical: SBSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(SBSpacing.sm),
                decoration: BoxDecoration(
                  color: (iconColor ?? theme.colorScheme.primary).withValues(
                    alpha: 0.1,
                  ),
                  borderRadius: BorderRadius.circular(SBRadius.sm),
                ),
                child: Icon(
                  icon,
                  size: SBSizes.iconMd,
                  color: iconColor ?? theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: SBSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: SBSpacing.xxs),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
