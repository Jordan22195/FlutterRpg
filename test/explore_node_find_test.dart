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
import 'package:rpg/widgets/node_stage.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/theme/hearth_theme.dart';

// Finding a node plays no reveal: the explore stage stays as it was. The
// node's group stands on a disc in the zone palette's shadow colour.
Future<void> pumpNode(
  WidgetTester tester,
  GameSession session,
  NodeId node,
) async {
  final world = session.worldController;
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
        home: Scaffold(body: ExploreNodeScreen(node: node)),
      ),
    ),
  );
}

GameSession buildSession(WidgetTester tester) {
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
  return session;
}

void main() {
  testWidgets('the group stands on one platform in the theme\'s colours', (
    tester,
  ) async {
    final session = buildSession(tester);
    final world = session.worldController;
    final zoneId = session.saveGameData.playerData.currentZoneId;
    final node = world
        .nodeViews(zoneId)
        .firstWhere(
          (v) =>
              v.kind == NodeTileKind.rumour && !NodeService.isDungeon(v.node),
        )
        .node;
    await pumpNode(tester, session, node);
    await tester.pump();

    final stage = find.byKey(const ValueKey('explore-node-stage'));
    final platform = find.byKey(const ValueKey('explore-node-platform'));
    expect(tester.getSize(stage).height, NodeStageLayout.stageHeight);
    if (NodeStage.showPlatform) {
      expect(find.descendant(of: stage, matching: platform), findsOneWidget);
      // one flat oval, no lit middle, coloured from the zone palette the
      // screen stands in, so it follows the theme
      final palette = tester.element(platform).palette;
      final shape =
          tester.widget<DecoratedBox>(platform).decoration as ShapeDecoration;
      expect(shape.shape, isA<OvalBorder>());
      expect(shape.gradient, isNull);
      expect(shape.color, NodeStage.platformColor(palette));
    } else {
      expect(platform, findsNothing);
    }
    // one slot per entity it feeds, every foot on the platform; unfound,
    // each is a "?"
    final fed = node.definition.entities.toSet().length;
    final stageRect = tester.getRect(stage);
    final oval = NodeStageLayout.platform(
      stageRect.size,
    ).shift(stageRect.topLeft);
    for (var i = 0; i < fed; i++) {
      final slot = tester.getRect(find.byKey(ValueKey('explore-node-slot-$i')));
      final foot = Offset(slot.center.dx, slot.top + slot.height * 0.93);
      final dx = (foot.dx - oval.center.dx) / (oval.width / 2);
      final dy = (foot.dy - oval.center.dy) / (oval.height / 2);
      expect(dx * dx + dy * dy, lessThan(1), reason: 'slot $i');
    }
    expect(
      find.descendant(
        of: stage,
        matching: find.byKey(const ValueKey('node-find-unknown')),
      ),
      findsNWidgets(fed),
    );

    await tester.pumpWidget(const SizedBox());
    session.dispose();
  });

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

      await pumpNode(tester, session, rumour);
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
