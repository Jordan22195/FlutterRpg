import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/data/ui_state.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/inventory_screen.dart';
import 'package:rpg/screens/main_shell.dart';
import 'package:rpg/screens/settings_screen.dart';
import 'package:rpg/screens/skills_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/widgets/hearth_nav_bar.dart';
import 'package:rpg/widgets/skil_tile.dart';

// Every tab other than Action and Map swipes back to them from its root,
// as the Gear tab does (gear_back_swipe_test); and the skill ring's level
// badge lets the ring show through. Fixed pumps, as in action_tab_test: the
// session's periodic timers never settle.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

Finder navTab(String label) =>
    find.descendant(of: find.byType(HearthNavBar), matching: find.text(label));

GameSession sessionOf(WidgetTester tester) => Provider.of<GameSession>(
  tester.element(find.byType(MainShell)),
  listen: false,
);

Future<void> boot(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
  );
  await settle(tester);
}

Future<void> swipeFromLeftEdge(WidgetTester tester, Finder screen) async {
  final rect = tester.getRect(screen);
  await tester.dragFrom(
    Offset(rect.left + 4, rect.center.dy),
    const Offset(200, 0),
  );
  await settle(tester);
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  for (final (label, tab, screen) in [
    ('Skills', ShellTab.skills, SkillsScreen),
    ('Inventory', ShellTab.inventory, InventoryScreen),
    ('Settings', ShellTab.settings, SettingsScreen),
  ]) {
    testWidgets('a swipe in from $label\'s left edge goes back to the Map', (
      tester,
    ) async {
      await boot(tester);
      await tester.tap(navTab(label));
      await settle(tester);
      expect(sessionOf(tester).saveGameData.uiState.tab, tab);

      await swipeFromLeftEdge(tester, find.byType(screen));

      expect(sessionOf(tester).saveGameData.uiState.tab, ShellTab.map);
      await unmount(tester);
    });
  }

  testWidgets('a screen pushed over a tab\'s root keeps its own swipe', (
    tester,
  ) async {
    await boot(tester);
    await tester.tap(navTab('Settings'));
    await settle(tester);
    Navigator.of(tester.element(find.byType(SettingsScreen))).push(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: Text('sub-screen marker')),
      ),
    );
    await settle(tester);

    // the swipe pops the pushed page rather than leaving the tab
    await swipeFromLeftEdge(tester, find.text('sub-screen marker'));

    expect(sessionOf(tester).saveGameData.uiState.tab, ShellTab.settings);
    expect(find.text('sub-screen marker'), findsNothing);
    await unmount(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  test('the level badge is see-through, so the ring shows behind it', () {
    expect(SkillTile.badgeOpacity, inInclusiveRange(0.3, 0.8));
  });
}
