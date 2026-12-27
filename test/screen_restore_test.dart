import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/main.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/data/ui_state.dart';
import 'package:rpg/screens/action_screen.dart';
import 'package:rpg/screens/encounter_screen.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/screens/inventory_screen.dart';
import 'package:rpg/screens/map_screen.dart';
import 'package:rpg/services/file_manager_service.dart';

// Boots the real app from a save carrying ui state and verifies the
// player lands back on the screen they force-closed on.
// Fixed pumps instead of pumpAndSettle for the same reason as
// screen_navigation_test: BuffController's periodic timer never settles.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

// round-trips the save through JSON, exactly like a write to disk
Map<String, dynamic> toRawSave(SaveGameData save) {
  return jsonDecode(jsonEncode(save.toJson())) as Map<String, dynamic>;
}

SaveGameData newSave() {
  final factory = GameSessionFactory();
  return factory.newGame(factory.catalog1());
}

void main() {
  testWidgets('relaunch restores the Action tab on the entity screen', (
    tester,
  ) async {
    // the anvil has to be standing in the zone the save is in, or this is
    // the fallback case below rather than the restore one — so take the
    // zone from the catalog rather than naming one that has an anvil today
    final zoneId = ZoneId.values.firstWhere(
      (z) => z.definition.permanentEntities.contains(EntityId.ANVIL),
    );

    final save = newSave();
    save.playerData.currentZoneId = zoneId;
    save.playerData.currentEntityViewId = EntityId.ANVIL;
    save.uiState.tab = ShellTab.action;
    save.uiState.actionTarget = UiState.actionEntity;
    save.uiState.actionZone = zoneId;

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    // lands on the anvil's crafting screen
    // the station's header names the skill it trains
    expect(find.text('Blacksmithing'), findsOneWidget);

    // backing out goes to the map: browsing is the Map tab's
    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back));
    await settle(tester);
    expect(find.byType(MapScreen), findsOneWidget);
  });

  testWidgets('an entity missing from the zone lands on the map instead', (
    tester,
  ) async {
    const zoneId = ZoneId.SOUTHWOOD_FOREST;
    final save = newSave();
    save.playerData.currentZoneId = zoneId;
    // goblins are discovered entities; a new game hasn't found one
    save.playerData.currentEntityViewId = EntityId.GOBLIN;
    save.uiState.tab = ShellTab.action;
    save.uiState.actionTarget = UiState.actionEntity;

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.byType(EncounterScreen), findsNothing);
  });

  testWidgets('relaunch restores an old node key as the exploration screen', (
    tester,
  ) async {
    final save = newSave();
    final zoneId = save.playerData.currentZoneId;
    final node = NodeId.inZone(zoneId).first;
    save.uiState.tab = ShellTab.action;
    save.uiState.actionTarget = 'node:${node.name}';
    save.uiState.actionZone = zoneId;

    // phone-sized: the exploration screen's header is as tall as the window
    // is wide, and on a wide window it pushes the tiles and its back arrow
    // off the bottom
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    // a node's own screen is gone: its key restores the exploration
    // screen, where the node is a tile
    final screen = tester.widget<ExploreScreen>(find.byType(ExploreScreen));
    expect(screen.exploration, isTrue);
    expect(find.byKey(ValueKey('node-${node.name}')), findsOneWidget);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back).last);
    await settle(tester);
    expect(find.byType(MapScreen), findsOneWidget);
  });

  testWidgets('an explore target that no longer exists opens no node', (
    tester,
  ) async {
    final save = newSave();
    save.uiState.tab = ShellTab.action;
    save.uiState.actionTarget = 'node:NOT_A_NODE';

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    expect(find.byType(ActionScreen, skipOffstage: false), findsOneWidget);
  });

  testWidgets('relaunch restores the zone the Map tab was open on', (
    tester,
  ) async {
    final save = newSave();
    final zoneId = save.playerData.currentZoneId;
    save.uiState.tab = ShellTab.map;
    save.uiState.mapZone = zoneId;

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    expect(find.byType(ExploreScreen), findsOneWidget);
    expect(find.text(zoneId.definition.name), findsWidgets);
  });

  testWidgets('relaunch restores a dungeon floor mid-fight', (tester) async {
    // a floor's entity lives in the run, not in any zone, so restoring the
    // encounter above a dungeon can't go through the zone entity lookup
    final save = newSave();
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    session.dungeonController.startSlot(DungeonId.SPIDER_DEN, 0);
    session.encounterController.doEncounterAction(1);
    save.uiState.tab = ShellTab.action;
    save.uiState.actionTarget = 'dungeon:${DungeonId.SPIDER_DEN.name}';
    // the app was closed on this card for long enough to be worth a
    // report, but not long enough to finish the floor or the player
    for (final id in [SkillId.ATTACK, SkillId.DEFENCE, SkillId.HITPOINTS]) {
      final skill = save.playerData.skillData[id]!;
      skill.xp = skill.xpTable[99];
    }
    save.playerData.hitpoints = session.playerDataService.getStatTotals(
      save.playerData,
    )[SkillId.HITPOINTS]!;
    save.playerData.lastActionTime = DateTime.now().subtract(
      const Duration(seconds: 6),
    );
    final raw = toRawSave(save);
    session.dispose();

    await tester.pumpWidget(
      MyApp(rawSave: raw, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    // the gap survived the restore and settled. it used not to: the screen
    // restore started the card itself, and starting stamps lastActionTime
    expect(find.text('While you were away'), findsOneWidget);
    // the button skips the report's rollout first, then closes it
    final skip = find.widgetWithText(FilledButton, 'Skip');
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip);
      await tester.pump();
    }
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await settle(tester);

    // back on the card's encounter, not stopped at the card list: the run
    // says which floor, the save only which dungeon
    expect(find.byType(EncounterScreen), findsOneWidget);
    expect(find.text('Den Spider'), findsWidgets);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back));
    await settle(tester);
    expect(find.text('Webbed Thicket'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('relaunch restores the active tab', (tester) async {
    final save = newSave();
    save.uiState.tab = ShellTab.inventory;

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    // the inventory tab is the one on stage
    expect(find.byType(InventoryScreen), findsOneWidget);
  });

  testWidgets('a save from before the Action tab lands on its screen there', (
    tester,
  ) async {
    final zoneId = ZoneId.values.firstWhere(
      (z) => z.definition.permanentEntities.contains(EntityId.ANVIL),
    );
    final save = newSave();
    save.playerData.currentZoneId = zoneId;
    save.playerData.currentEntityViewId = EntityId.ANVIL;
    final raw = toRawSave(save);
    // the old shape: one map tab carrying every screen
    raw['uiState'] = {
      'tabIndex': 0,
      'mapRouteStack': ['explore', 'crafting'],
      'dungeonId': 'NULL',
      'dungeonSlot': -1,
      'exploreTarget': '',
    };

    await tester.pumpWidget(
      MyApp(rawSave: raw, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    expect(find.text('Blacksmithing'), findsOneWidget);
  });
}
