import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/ui_state.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/crafting_screen.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/screens/gear_screen.dart';
import 'package:rpg/screens/main_shell.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/widgets/hearth_nav_bar.dart';

// A swipe in from the Gear screen's left edge goes back to where the player
// was: the Action tab's screen, or the Map. Fixed pumps, as in
// action_tab_test: the session's periodic timers never settle.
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

Future<void> openGearAndSwipeBack(WidgetTester tester) async {
  await tester.tap(navTab('Gear'));
  await settle(tester);
  expect(sessionOf(tester).saveGameData.uiState.tab, ShellTab.gear);
  expect(find.byType(GearScreen), findsOneWidget);
  final gear = tester.getRect(find.byType(GearScreen));
  await tester.dragFrom(
    Offset(gear.left + 4, gear.center.dy),
    const Offset(200, 0),
  );
  await settle(tester);
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  testWidgets('from the Map, the swipe goes back to the Map', (tester) async {
    await boot(tester);
    expect(sessionOf(tester).saveGameData.uiState.tab, ShellTab.map);

    await openGearAndSwipeBack(tester);

    expect(sessionOf(tester).saveGameData.uiState.tab, ShellTab.map);
    expect(find.byType(GearScreen), findsNothing);
    await unmount(tester);
  });

  testWidgets('from the Action tab, the swipe goes back to its screen', (
    tester,
  ) async {
    await boot(tester);
    await tester.tap(
      find.byKey(ValueKey('map-node-${ZoneId.TUTORIAL_FARM.name}')),
    );
    await settle(tester);
    await tester.tap(find.text('Enter'));
    await settle(tester);
    expect(find.byType(ExploreScreen), findsOneWidget);
    final anvil = find.text(EntityId.ANVIL.definition.name);
    await tester.dragUntilVisible(
      anvil,
      find.byType(Scrollable).first,
      const Offset(0, -120),
    );
    await settle(tester);
    await tester.tap(anvil);
    await settle(tester);
    expect(find.byType(CraftingScreen), findsOneWidget);
    final session = sessionOf(tester);
    expect(session.saveGameData.uiState.tab, ShellTab.action);

    await openGearAndSwipeBack(tester);

    expect(session.saveGameData.uiState.tab, ShellTab.action);
    expect(session.saveGameData.uiState.actionTarget, UiState.actionEntity);
    expect(find.byType(CraftingScreen), findsOneWidget);
    await unmount(tester);
  });
}
