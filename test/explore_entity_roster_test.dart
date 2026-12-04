import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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
import 'package:rpg/widgets/zone_entity_tile.dart';

// The Entities tab gives every entity the zone's nodes feed a tile: a found
// one as its farm tile, one still unfound as a black silhouette with "???"
// in place of its name and its level.
void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<GameSession> pumpExplore(WidgetTester tester) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    final session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );

    // the art is real io, so it loads outside the fake clock — and before
    // the screen mounts, so the header finds it ready rather than starting
    // its own load under the fake clock
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/images/zones/farm.png'),
        tester.element(find.byType(SizedBox)),
      ),
    );

    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);

    // phone sized, so the list is long enough to scroll
    tester.view.physicalSize = const Size(414, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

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
        child: const MaterialApp(home: Scaffold(body: ExploreScreen())),
      ),
    );
    await settle(tester);
    await settle(tester);

    return session;
  }

  testWidgets('unfound entities show as ??? silhouettes', (tester) async {
    final session = await pumpExplore(tester);
    final world = session.worldController;
    final zone = world.viewedZoneId;
    final roster = world.zoneEncounterRoster(zone);
    final found = {for (final g in world.farmGroups(zone)) g.pool.id};

    expect(roster, isNotEmpty);
    expect(roster.where((id) => !found.contains(id)), isNotEmpty);
    for (final id in roster) {
      final key = found.contains(id) ? 'farm-${id.name}' : 'unfound-${id.name}';
      expect(
        find.byKey(ValueKey(key), skipOffstage: false),
        findsOneWidget,
        reason: id.name,
      );
    }

    final unfound = roster.firstWhere((id) => !found.contains(id));
    final tile = find.byKey(
      ValueKey('unfound-${unfound.name}'),
      skipOffstage: false,
    );
    expect(
      find.descendant(
        of: tile,
        matching: find.text('???'),
        skipOffstage: false,
      ),
      findsNWidgets(2),
    );
    expect(
      find.descendant(
        of: tile,
        matching: find.text(unfound.build().name),
        skipOffstage: false,
      ),
      findsNothing,
    );
    final sprite = tester.widget<ZoneEntityTile>(tile);
    expect(sprite.silhouette, isTrue);

    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(tile);
    await tester.pump();
    expect(find.textContaining('explore this zone to find it'), findsOneWidget);

    session.dispose();
  });
}
