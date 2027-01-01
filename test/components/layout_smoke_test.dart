import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_alert.dart';
import 'package:screenshot_brain/core/components/sb_alert_banner.dart';
import 'package:screenshot_brain/core/components/sb_avatar.dart';
import 'package:screenshot_brain/core/components/sb_avatar_group.dart';
import 'package:screenshot_brain/core/components/sb_badge.dart';
import 'package:screenshot_brain/core/components/sb_badge_alt.dart';
import 'package:screenshot_brain/core/components/sb_breadcrumbs.dart';
import 'package:screenshot_brain/core/components/sb_chip.dart';
import 'package:screenshot_brain/core/components/sb_divider_text.dart';
import 'package:screenshot_brain/core/components/sb_empty_state_action.dart';
import 'package:screenshot_brain/core/components/sb_empty_state_alt.dart';
import 'package:screenshot_brain/core/components/sb_list_tile.dart';
import 'package:screenshot_brain/core/components/sb_pill_badge.dart';
import 'package:screenshot_brain/core/components/sb_ribbon_banner.dart';
import 'package:screenshot_brain/core/components/sb_tab_button.dart';

// Each component is laid out inside a narrow, loosely-constrained column so
// layout assumptions (fixed widths, shrink-wrapped rows with flex children)
// surface as test failures instead of runtime asserts on device.
Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 320,
        child: SingleChildScrollView(child: child),
      ),
    ),
  ),
);

/// Layout smoke tests ensuring component entries render cleanly at a narrow
/// 320px width.
void main() {
  final cases = <String, Widget>{
    'SbAlert': const SbAlert(title: 'Heads up'),
    'SbAlertBanner': const SbAlertBanner(message: 'Offline'),
    'SbAvatar': const SbAvatar(initials: 'YK'),
    'SbAvatarGroup': const SbAvatarGroup(
      imageUrls: [
        'https://example.invalid/a.png',
        'https://example.invalid/b.png',
        'https://example.invalid/c.png',
      ],
    ),
    'SbBadge': const SbBadge(label: 'New'),
    'SbBadgeAlt': const SbBadgeAlt(label: 'Beta'),
    'SbBreadcrumbs': SbBreadcrumbs(paths: const ['Home', 'Screenshots']),
    'SbChip': const SbChip(label: 'Food'),
    'SbDividerText': const SbDividerText(text: 'or'),
    'SbEmptyStateAction': SbEmptyStateAction(
      icon: Icons.search,
      title: 'No results',
      description: 'Try another search.',
      actionLabel: 'Clear',
      onAction: () {},
    ),
    'SbEmptyStateAlt': const SbEmptyStateAlt(
      icon: Icons.search,
      title: 'No results',
      description: 'Try another search.',
    ),
    'SbListTile': const SbListTile(title: 'Row title', subtitle: 'Subtitle'),
    'SbPillBadge': const SbPillBadge(text: '9+'),
    'SbRibbonBanner': const SbRibbonBanner(
      text: 'NEW',
      child: SizedBox(width: 160, height: 90),
    ),
    'SbTabButton': SbTabButton(label: 'Overview', isSelected: true, onTap: () {}),
  };

  for (final entry in cases.entries) {
    testWidgets('${entry.key} lays out cleanly at 320px', (tester) async {
      await tester.pumpWidget(_host(entry.value));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.takeException(),
        isNull,
        reason: '${entry.key} threw during layout',
      );
    });
  }
}
