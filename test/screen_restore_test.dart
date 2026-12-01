import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/main.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/encounter_screen.dart';
import 'package:rpg/screens/explore_node_screen.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/screens/inventory_screen.dart';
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
  testWidgets('relaunch restores the map tab stack down to the entity '
      'screen', (tester) async {
    // the anvil has to be standing in the zone the save is in, or this is
    // the fallback case below rather than the restore one — so take the
    // zone from the catalog rather than naming one that has an anvil today
    final zoneId = ZoneId.values.firstWhere(
      (z) => z.definition.permanentEntities.contains(EntityId.ANVIL),
    );

    final save = newSave();
    save.playerData.currentZoneId = zoneId;
    save.playerData.currentEntityViewId = EntityId.ANVIL;
    save.uiState.tabIndex = 0;
    save.uiState.mapRouteStack = ['explore', 'crafting'];

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    // lands on the anvil's crafting screen
    // the station's header names the skill it trains
    expect(find.text('Blacksmithing'), findsOneWidget);

    // the restored stack pops back through explore
    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back));
    await settle(tester);
    expect(find.text(zoneId.definition.name), findsWidgets);
  });

  testWidgets('an entity missing from the zone falls back to the nearest '
      'restorable ancestor', (tester) async {
    const zoneId = ZoneId.SOUTHWOOD_FOREST;
    final save = newSave();
    save.playerData.currentZoneId = zoneId;
    // goblins are discovered entities; a new game hasn't found one
    save.playerData.currentEntityViewId = EntityId.GOBLIN;
    save.uiState.tabIndex = 0;
    save.uiState.mapRouteStack = ['explore', 'encounter'];

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    // explore screen restored, encounter screen skipped
    expect(find.text(zoneId.definition.name), findsWidgets);
    expect(find.text('Action'), findsNothing);
  });

  testWidgets('relaunch restores the explore encounter on its node', (
    tester,
  ) async {
    final save = newSave();
    final zoneId = save.playerData.currentZoneId;
    final node = NodeId.inZone(zoneId).first;
    save.uiState.tabIndex = 0;
    save.uiState.mapRouteStack = ['explore', ExploreNodeScreen.routeName];
    save.uiState.exploreTarget = 'node:${node.name}';

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    final screen = tester.widget<ExploreNodeScreen>(
      find.byType(ExploreNodeScreen),
    );
    expect(screen.node, node);

    // the zone sits under it
    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back).last);
    await settle(tester);
    expect(find.byType(ExploreNodeScreen), findsNothing);
    expect(find.byType(ExploreScreen), findsOneWidget);
  });

  testWidgets('an explore target that no longer exists stops at the zone', (
    tester,
  ) async {
    final save = newSave();
    save.uiState.tabIndex = 0;
    save.uiState.mapRouteStack = ['explore', ExploreNodeScreen.routeName];
    save.uiState.exploreTarget = 'node:NOT_A_NODE';

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    expect(find.byType(ExploreNodeScreen), findsNothing);
    expect(find.byType(ExploreScreen), findsOneWidget);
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
    save.uiState.tabIndex = 0;
    save.uiState.mapRouteStack = ['dungeon', 'encounter'];
    save.uiState.dungeonId = DungeonId.SPIDER_DEN;
    save.uiState.dungeonSlot = 0;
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
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await settle(tester);

    // back on the card's encounter, not stopped at the card list
    expect(find.byType(EncounterScreen), findsOneWidget);
    expect(find.text('Giant Spider'), findsWidgets);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back));
    await settle(tester);
    expect(find.text('Webbed Thicket'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('relaunch restores the active tab', (tester) async {
    final save = newSave();
    save.uiState.tabIndex = 2;

    await tester.pumpWidget(
      MyApp(rawSave: toRawSave(save), fileManagerService: FileManagerService()),
    );
    await settle(tester);

    // the inventory tab is the one on stage
    expect(find.byType(InventoryScreen), findsOneWidget);
  });
}
