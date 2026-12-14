import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/hidden_cache_loot.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/action_queue_controller.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/chest_loot_dialog.dart';
import 'package:rpg/widgets/icon_renderer.dart';

// A found hidden cache is a tile on the explore screen, not a bag item:
// tapping it opens the chest dialog, ready to open them all, and opening
// them takes the tile away.
void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('a cache tile opens its stack in the chest dialog', (
    tester,
  ) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const zone = ZoneId.TUTORIAL_FARM;
    save.playerData.currentZoneId = zone;
    save.playerData.currentZoneViewId = zone;
    final cache = hiddenCacheOf(zone)!;
    session.explorationService.addEntityToZone(cache, 4, zone, save.worldData);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<GameSession>.value(value: session),
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<BuffController>.value(
            value: session.buffController,
          ),
          ChangeNotifierProvider<CraftingController>.value(
            value: session.craftingController,
          ),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
          ChangeNotifierProvider<ActionTimingController>.value(
            value: session.actionTimingController,
          ),
          ChangeNotifierProvider<ActionQueueController>.value(
            value: session.actionQueueController,
          ),
          ChangeNotifierProvider<PlayerDataController>.value(
            value: session.playerDataController,
          ),
          // the status row over the art reads the encounter for its
          // damage numbers
          ChangeNotifierProvider<EncounterController>.value(
            value: session.encounterController,
          ),
        ],
        // the caches sit with the nodes, on the exploration screen
        child: const MaterialApp(
          home: Scaffold(body: ExploreScreen(exploration: true)),
        ),
      ),
    );
    await settle(tester);

    final tile = find.byKey(ValueKey(cache));
    expect(tile, findsOneWidget);
    expect(find.text(cache.definition.name), findsOneWidget);

    await tester.tap(tile);
    await settle(tester);
    expect(find.byType(ChestLootDialog), findsOneWidget);
    // a cache dialog starts on "Open all"
    expect(find.text('Open 4 chests'), findsOneWidget);

    await tester.tap(find.text('Open 4 chests'));
    await tester.pump();
    expect(find.text('Opening 4 chests'), findsOneWidget);
    await tester.pump(ChestLootDialog.openingTime + const Duration(seconds: 1));
    expect(find.text('4 CHESTS OPENED'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(session.worldController.hiddenCachesWaiting(cache), 0);

    await tester.tap(find.text('Done'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(ChestLootDialog), findsNothing);
    // the found tile is gone, and nothing stands in for it: an unfound
    // cache waits in the Info tab until exploring turns up another
    expect(find.byKey(ValueKey('find-flash-${cache.name}')), findsNothing);
    expect(find.byKey(ValueKey(cache)), findsNothing);
    session.dispose();
  });
}
