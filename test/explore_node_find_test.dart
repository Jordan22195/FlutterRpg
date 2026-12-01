import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/action_queue_controller.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/controllers/potion_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/node_view.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/explore_node_screen.dart';
import 'package:rpg/services/node_service.dart';

// Finding a node plays no reveal: the explore stage stays as it was.
void main() {
  testWidgets(
    'a find on the picked rumour plays no reveal: the stage stays put',
    (tester) async {
      final factory = GameSessionFactory();
      final catalogs = factory.catalog1();
      final save = factory.newGame(catalogs);
      final session = factory.create(
        save: save,
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
      registerCatalogIconResolvers();
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final world = session.worldController;
      final zoneId = save.playerData.currentZoneId;
      final zone = save.worldData.zones[zoneId]!;
      final rumour = world
          .nodeViews(zoneId)
          .firstWhere(
            (v) =>
                v.kind == NodeTileKind.rumour && !NodeService.isDungeon(v.node),
          )
          .node;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<GameSession>.value(value: session),
            ChangeNotifierProvider<WorldController>.value(value: world),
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
            ChangeNotifierProvider<PotionController>.value(
              value: session.potionController,
            ),
            ChangeNotifierProvider<ActionQueueController>.value(
              value: session.actionQueueController,
            ),
            ChangeNotifierProvider<PlayerDataController>.value(
              value: session.playerDataController,
            ),
            ChangeNotifierProvider<EncounterController>.value(
              value: session.encounterController,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(body: ExploreNodeScreen(node: rumour)),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('explore-node-stage')), findsOneWidget);

      world.exploreNode(rumour);
      // one hit short of found, so the next landed explore finds it
      final target = world.targetOn(zoneId, rumour)!;
      zone.nodes.putIfAbsent(rumour, NodeState.new).damage = target.maxHp - 1;
      for (var i = 0; i < 200; i++) {
        world.doExplore(1);
        if (world.lastExploreResult!.events.isNotEmpty) break;
      }
      expect(world.lastExploreResult!.events, isNotEmpty);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('node-reveal-stage')), findsNothing);
      expect(find.byKey(const ValueKey('node-reveal-tally')), findsNothing);
      expect(find.byKey(const ValueKey('explore-node-stage')), findsOneWidget);

      world.stopExplore();
      await tester.pumpWidget(const SizedBox());
      session.dispose();
    },
  );
}
