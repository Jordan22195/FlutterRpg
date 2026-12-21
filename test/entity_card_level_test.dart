import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/action_queue_controller.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/encounter_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/controllers/potion_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/action_result.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/entity_opener.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/services/entity_screen_router_service.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/level_standing.dart';
import 'package:rpg/theme/game_colors.dart';
import 'package:rpg/widgets/segmented_tabs.dart';
import 'package:rpg/widgets/exploration_style.dart';
import 'package:rpg/widgets/fill_bar.dart';
import 'package:rpg/widgets/place_tile.dart';
import 'package:rpg/widgets/node_tile.dart';
import 'package:rpg/widgets/primary_button.dart';
import 'package:rpg/widgets/station_tile.dart';
import 'package:rpg/widgets/zone_entity_tile.dart';
import 'package:rpg/widgets/dungeon_banner.dart';
import 'package:rpg/widgets/icon_renderer.dart';
import 'package:rpg/widgets/info_sheet.dart';
import 'package:rpg/widgets/progress_bars.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/services/path_discovery_service.dart';
import 'support/gathering_tools.dart';
import 'support/explore_nodes.dart';

/// A zone card says how hard the thing is, not what skill it trains — the
/// frame's tint and the filter chips already carry the kind. A combat
/// entity's meta line leads with its level ("Lv 3 · 1.57k"); a gathering
/// node's with the defence its skill is rolled against.
void main() {
  /// The zone the explore screen is showing, for [entityTile].
  var tileZone = ZoneId.TUTORIAL_FARM;

  /// [id]'s first node in the zone on screen.
  /// (drawn as it, else the first that feeds it at all).
  NodeId firstNode(EntityId id) {
    final zoneNodes = NodeId.inZone(tileZone);
    return zoneNodes.firstWhere(
      (n) => n.definition.entity == id,
      orElse: () => zoneNodes.firstWhere((n) => n.definition.feeds(id)),
    );
  }

  /// [id]'s tile on the zone screen: a node-fed entity's farm tile in the
  /// Encounters grid, and anything else — a station, a banner — under its
  /// own id.
  Finder entityTile(Object id) {
    if (id is EntityId) {
      for (final n in NodeId.inZone(tileZone)) {
        if (n.definition.feeds(id) && !NodeService.isDungeon(n)) {
          return find.byKey(ValueKey('farm-${id.name}'));
        }
      }
      return find.byKey(ValueKey<EntityId>(id));
    }
    return find.byKey(ValueKey(id));
  }

  /// [id]'s first node's tile on the exploration screen (nodes are that
  /// grid's tiles — design/EXPLORATION_NODES.md).
  Finder nodeTile(EntityId id) =>
      find.byKey(ValueKey('node-${firstNode(id).name}'));

  /// The pond's card in the Farm section: fishing sits with the farms.
  Finder pondCard() => find.byKey(const ValueKey('farm-TRANQUIL_POND'));

  /// Discovers [entity] on its first node in [zone], as exploring would.
  void discoverNode(GameSession session, Zone zone, EntityId entity) {
    final nodes = NodeService();
    final world = session.saveGameData.worldData;
    // a zone with no node feeding it has nothing to discover
    if (!NodeId.inZone(zone.id).any((n) => n.definition.feeds(entity))) return;
    final node = firstNode(entity);
    if (zone.nodes[node]?.isDiscovered(entity) ?? false) return;
    nodes.settle(zone, DateTime.now());
    nodes.discover(zone, world, node, NodeEntry(entity), DateTime.now());
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// The meta line on [id]'s card, when it leads with level [level].
  /// [id]'s tile reads [level] beside [skill]'s icon.
  bool showsLevel(WidgetTester tester, EntityId id, SkillId skill, int level) {
    final tile = entityTile(id);
    final icon = find.descendant(
      of: tile,
      matching: find.byWidgetPredicate(
        (w) => w is IconRenderer<SkillId> && w.id == skill,
      ),
    );
    // the level, not the count chip beside it, which can read the same
    final numbers = find
        .descendant(of: tile, matching: find.text('$level'))
        .evaluate()
        .where((e) => e.findAncestorWidgetOfExactType<CountPill>() == null)
        .toList();
    if (icon.evaluate().isEmpty || numbers.isEmpty) return false;
    // side by side on one line
    final iconY = tester.getCenter(icon).dy;
    return numbers.any((e) {
      final box = e.renderObject! as RenderBox;
      final y = box.localToGlobal(box.size.center(Offset.zero)).dy;
      return (y - iconY).abs() < 4;
    });
  }

  /// Text rendered on [id]'s card. The resource sub-tab chips carry skill
  /// names of their own, so a card claim has to be scoped to the card.
  Finder cardText(EntityId id, String text) =>
      find.descendant(of: entityTile(id), matching: find.text(text));

  /// [tools] equips the starter axe, pickaxe and rod, so trees, ore and
  /// the pond read as workable; off, they read as locked.
  Future<GameSession> pumpExplore(
    WidgetTester tester, {
    bool tools = true,
    // stands the player in another zone; the starting one by default
    ZoneId? zoneId,
    NavigatorObserver? observer,
    // routes pushed inside the Scaffold, as the shell's tab navigators are
    bool nested = false,
    // opens the exploration screen, where the node tiles are; the zone
    // screen (the farm, stations and dungeons) otherwise
    bool exploration = false,
    // finds every node in the zone and explores it to 75%, which opens
    // its dungeon
    bool dungeonOpen = false,
    // stands in for the shell, which opens entity screens on the Action tab
    EntityOpener? opener,
  }) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    if (tools) equipGatheringTools(save);
    // Exploration 2: the farm's hedgerow, orchard and coop open (chickens
    // and trees live there), the pasture at 3 stays locked
    final explorationSkill = save.playerData.skillData[SkillId.EXPLORATION]!;
    explorationSkill.xp = explorationSkill.xpTable[2];
    if (zoneId != null) {
      save.playerData.currentZoneId = zoneId;
      save.playerData.currentZoneViewId = zoneId;
    }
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

    // a fight and a gathering node, side by side in the starting zone
    tileZone = save.playerData.currentZoneId;
    final zone = save.worldData.zones[save.playerData.currentZoneId]!;
    if (!PathDiscoveryService.usesSignpost(zone.id)) {
      discoverNode(session, zone, EntityId.CHICKEN);
      discoverNode(session, zone, EntityId.TREE);
    }
    if (dungeonOpen) {
      final world = session.saveGameData.worldData;
      for (final n in NodeService.explorable(zone.id)) {
        exploreNodeFully(zone, world, n);
      }
      exploreZoneTo(zone, NodeService.dungeonPercent);
      expect(NodeService.dungeonOpen(zone), isTrue);
    }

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
          ChangeNotifierProvider<PotionController>.value(
            value: session.potionController,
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
          if (opener != null) Provider<EntityOpener>.value(value: opener),
        ],
        child: MaterialApp(
          navigatorObservers: [?observer],
          // the shell's Scaffold sits under every pushed route in the app
          // (the exploration screen is pushed on top of this one), so a
          // route here needs the Material it would have found there
          builder: (_, child) => Material(child: child),
          home: Scaffold(
            body: nested
                ? Navigator(
                    onGenerateRoute: (_) => MaterialPageRoute(
                      builder: (_) => const ExploreScreen(),
                    ),
                  )
                : const ExploreScreen(),
          ),
        ),
      ),
    );
    await settle(tester);
    final tab = find.descendant(
      of: find.byKey(const ValueKey('zone-tabs')),
      matching: find.text('Exploration'),
    );
    if (exploration && tab.evaluate().isNotEmpty) {
      await tester.tap(tab);
      await settle(tester);
    }

    return session;
  }

  /// Stands everything the starting zone's table holds in it, as if every
  /// discovery had been found.
  Future<void> discoverAll(WidgetTester tester, GameSession session) async {
    final zone = session
        .saveGameData
        .worldData
        .zones[session.worldController.viewedZoneId]!;
    // each node's headline entity discovered, so the zone's whole table
    // stands (one node per entity)
    for (final n in NodeService.explorable(zone.id)) {
      discoverNode(session, zone, n.definition.entity);
    }
    // the zone's roads are among its discoveries too
    for (final to in ZoneTravelGraph.neighbours(zone.id)) {
      session.saveGameData.worldData.discoverRoad(zone.id, to);
    }
    session.worldController.refresh();
    await settle(tester);
  }

  testWidgets('a combat card shows the entity level, not "Combat"', (
    tester,
  ) async {
    final session = await pumpExplore(tester);

    final chicken = EntityId.CHICKEN.definition as CombatEntityDefinition;
    expect(chicken.level, 3);
    // the sword and the level, side by side in the tile's corner
    expect(
      showsLevel(tester, EntityId.CHICKEN, SkillId.ATTACK, chicken.level),
      isTrue,
    );
    expect(cardText(EntityId.CHICKEN, 'Combat'), findsNothing);

    session.dispose();
  });

  testWidgets('a gathering card reads "Lv" and the node defence', (
    tester,
  ) async {
    final session = await pumpExplore(tester);

    final tree = EntityId.TREE.definition as EncounterEntityDefinition;
    expect(cardText(EntityId.TREE, 'Lv ${tree.defence}'), findsOneWidget);
    expect(cardText(EntityId.TREE, 'Woodcutting'), findsNothing);

    // the pond farms with the rest: an encounter tile, with its level
    // corner and no count — it never runs out
    expect(tester.widget(pondCard()), isA<ZoneEntityTile>());
    expect(
      find.descendant(of: pondCard(), matching: find.byType(TileCorner)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: pondCard(), matching: find.byType(CountPill)),
      findsNothing,
    );

    session.dispose();
  });

  test('entityLevel is the combat level, or the gathering defence', () {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final session = factory.create(
      save: factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    final world = session.worldController;

    final queen = EntityId.GOBLIN_QUEEN.build() as EncounterEntity;
    final queenDef = EntityId.GOBLIN_QUEEN.definition as CombatEntityDefinition;
    // the catalog's level, not a copy of it — a rebalance moves the number
    // without changing the claim that a combat card reads its combat level
    expect(world.entityLevel(queen), queenDef.level);

    final tree = EntityId.TREE.build() as EncounterEntity;
    expect(world.entityLevel(tree), tree.defence);

    session.actionTimingController.stop();
    session.dispose();
  });

  testWidgets('stations and shops sit in their own section over the farm', (
    tester,
  ) async {
    final session = await pumpExplore(tester, exploration: false);

    final stations = find.text('STATIONS & SHOPS');
    expect(stations, findsOneWidget);
    // the discoveries are on the Exploration tab, not here
    expect(find.text('DISCOVERED'), findsNothing);
    expect(find.byType(ExploreNodeTile), findsNothing);
    // the always-there places are cards; nothing says they always are
    for (final id in [EntityId.ANVIL, EntityId.TANNERY, EntityId.FARMER]) {
      expect(tester.widget(entityTile(id)), isA<StationTile>(), reason: '$id');
    }
    expect(find.text('Always here'), findsNothing);
    expect(find.text('SHOP'), findsNothing);
    final anvil = tester.getRect(entityTile(EntityId.ANVIL));
    expect(tester.getRect(stations).bottom, lessThan(anvil.top));

    // the pond is a farm, not a station: it sits in the Farm section, under
    // the stations
    final farm = tester.getRect(find.text('ENCOUNTERS'));
    expect(anvil.bottom, lessThan(farm.top));
    expect(tester.getRect(pondCard()).top, greaterThan(farm.bottom));

    session.dispose();
  });

  testWidgets('no row carries a coloured stripe down its edge', (tester) async {
    final session = await pumpExplore(tester);

    Finder stripe(EntityId id) => find.descendant(
      of: entityTile(id),
      matching: find.byWidgetPredicate(
        (w) => w is Positioned && w.width == 4 && w.child is ColoredBox,
      ),
    );
    expect(stripe(EntityId.ANVIL), findsNothing);
    expect(stripe(EntityId.CHICKEN), findsNothing);
    expect(stripe(EntityId.TREE), findsNothing);

    session.dispose();
  });

  testWidgets('what has not been found is a rumour, never named', (
    tester,
  ) async {
    final session = await pumpExplore(tester);

    // the starting zone's discoverables, read off the catalog: the chicken
    // and the tree were found in pumpExplore, the rest were not
    final zone = session.worldController.viewedZoneDefinition();
    final unfound = zone.discoverableEntities
        .map((e) => e.id)
        .where((id) => id != EntityId.CHICKEN && id != EntityId.TREE)
        .toList();
    expect(unfound, isNotEmpty);

    expect(entityTile(EntityId.CHICKEN), findsOneWidget);
    expect(entityTile(EntityId.TREE), findsOneWidget);
    // the rest stand as rumours: a silhouette and "???", never a name
    expect(find.text('???'), findsWidgets);
    final grid = find.byType(PlaceGrid);
    for (final id in unfound) {
      if (id.definition is HiddenCacheEntityDefinition) continue;
      expect(
        find.descendant(of: grid, matching: find.text(id.definition.name)),
        findsNothing,
        reason: '$id',
      );
      for (final n in NodeId.inZone(tileZone)) {
        if (n.definition.entity != id) continue;
        expect(
          find.descendant(of: grid, matching: find.text(n.definition.name)),
          findsNothing,
          reason: n.name,
        );
      }
    }

    session.dispose();
  });

  testWidgets(
    'the explored percent fills in the zone colour, and says when complete',
    (tester) async {
      final session = await pumpExplore(tester, exploration: true);
      final zone = session.saveGameData.worldData.zones[tileZone]!;
      String count() => tester
          .widget<Text>(find.byKey(const ValueKey('discovered-count')))
          .textSpan!
          .toPlainText();
      SegmentedFillBar bar() => tester.widget<SegmentedFillBar>(
        find.byKey(const ValueKey('discovered-bar')),
      );
      // the zone's own progress colour, from the theme the bar is drawn in
      Color progress() => ExplorationColors.of(
        tester.element(find.byKey(const ValueKey('discovered-bar'))),
      ).progress;

      // the chicken and the tree are found: a little of the zone
      final start = NodeService.zonePercent(zone);
      expect(start, greaterThan(0));
      expect(count(), '$start%');
      expect(bar().total, 20);
      expect(bar().filled, start * 20 ~/ 100);
      expect(bar().foregroundColor, progress());

      exploreZoneTo(zone, 50);
      session.worldController.refresh();
      await settle(tester);
      expect(count(), '50%');
      expect(bar().filled, 10);

      exploreZoneTo(zone, 100);
      session.worldController.refresh();
      await settle(tester);
      expect(count(), '100% · Complete');
      expect(bar().value, 1);
      expect(bar().foregroundColor, progress());
      expect(
        tester.widget<Text>(find.text('EXPLORED')).style!.color,
        progress(),
      );

      session.dispose();
    },
  );

  testWidgets('with nothing found, an empty panel nudges you to explore', (
    tester,
  ) async {
    final session = await pumpExplore(tester, exploration: true);
    final zone = session
        .saveGameData
        .worldData
        .zones[session.worldController.viewedZoneId]!;
    zone.nodes.clear();
    zone.discoveredEntities.removeWhere(
      (e) => e.id == EntityId.CHICKEN || e.id == EntityId.TREE,
    );
    session.worldController.refresh();
    await settle(tester);

    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('discovered-count')))
          .textSpan!
          .toPlainText(),
      '0%',
    );
    // nothing found: the bar stays grey
    expect(
      tester
          .widget<SegmentedFillBar>(
            find.byKey(const ValueKey('discovered-bar')),
          )
          .foregroundColor,
      ExplorationColors.of(
        tester.element(find.byKey(const ValueKey('discovered-bar'))),
      ).textFaint,
    );
    expect(find.byKey(const ValueKey('nothing-found')), findsOneWidget);
    expect(find.text('Nothing found yet'), findsOneWidget);
    // the chicken's node is back to rumours: every cell a "???"
    final cells = NodeService.entriesOf(firstNode(EntityId.CHICKEN)).length;
    expect(
      find.descendant(
        of: nodeTile(EntityId.CHICKEN),
        matching: find.byKey(const ValueKey('node-find-unknown')),
      ),
      findsNWidgets(cells),
    );

    session.dispose();
  });

  testWidgets('the zone name carries no level badge', (tester) async {
    final session = await pumpExplore(tester);
    expect(
      find.bySemanticsLabel(RegExp('Zone exploration level')),
      findsNothing,
    );
    session.dispose();
  });

  testWidgets('encounters stand in the order the zone\'s nodes feed them', (
    tester,
  ) async {
    final session = await pumpExplore(tester);
    await discoverAll(tester, session);
    final ids = session.worldController.zoneEncounterRoster(tileZone);

    // the order the tiles sit in: row by row, left to right
    final onScreen =
        ids.where((id) => entityTile(id).evaluate().isNotEmpty).toList()
          ..sort((a, b) {
            final pa = tester.getTopLeft(entityTile(a));
            final pb = tester.getTopLeft(entityTile(b));
            final byRow = pa.dy.compareTo(pb.dy);
            return byRow != 0 ? byRow : pa.dx.compareTo(pb.dx);
          });
    expect(onScreen, ids);

    session.dispose();
  });

  testWidgets('encounters are tiles three to a row', (tester) async {
    final session = await pumpExplore(tester);

    // three equal columns inside the body's 16pt margins
    final width = (1000 - 2 * 16 - PlaceGrid.gap * 2) / 3;
    final tiles = find
        .descendant(
          of: find.byType(PlaceGrid),
          matching: find.byType(ZoneEntityTile),
        )
        .evaluate()
        .map((e) => tester.getRect(find.byWidget(e.widget)))
        .toList();
    expect(tiles.length, greaterThanOrEqualTo(4));
    for (final r in tiles) {
      expect(r.width, closeTo(width, 0.01));
    }
    expect(tiles[1].top, tiles[0].top);
    expect(tiles[2].top, tiles[0].top);
    expect(tiles[3].top, greaterThan(tiles[0].top));
    // and the found ones carry their sprite
    for (final id in [EntityId.CHICKEN, EntityId.TREE]) {
      expect(
        find.descendant(
          of: entityTile(id),
          matching: find.byKey(const ValueKey('zone-entity-sprite')),
        ),
        findsOneWidget,
        reason: '$id',
      );
    }

    session.dispose();
  });

  testWidgets('a node selects on its first tap, opens details on its next', (
    tester,
  ) async {
    final session = await pumpExplore(tester, exploration: true, nested: true);
    final node = firstNode(EntityId.CHICKEN);
    final zone = session
        .saveGameData
        .worldData
        .zones[session.worldController.viewedZoneId]!;
    zone.pickedTarget = null;
    session.worldController.refresh();
    await settle(tester);
    final tile = nodeTile(EntityId.CHICKEN);
    await tester.ensureVisible(tile);

    // the first tap selects it: no screen opens over the grid
    if (session.worldController.selectedNode(zone.id) != node) {
      await tester.tap(tile);
      await settle(tester);
    }
    expect(session.worldController.selectedNode(zone.id), node);
    expect(find.byKey(const ValueKey('node-detail-body')), findsNothing);

    // the next opens its details: each entity with its chance and rates
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('node-detail-body')), findsOneWidget);
    expect(find.byKey(const ValueKey('node-detail-CHICKEN')), findsOneWidget);
    Navigator.of(
      tester.element(find.byKey(const ValueKey('node-detail-body'))),
    ).pop();
    await tester.pumpAndSettle();

    // Explore explores the selected node
    await tester.tap(find.byType(ActionOrTravelButton).last);
    await settle(tester);
    expect(zone.pickedTarget, 'node:${node.name}');
    expect(session.worldController.exploringZone(), zone.id);

    session.actionTimingController.stop();
    session.dispose();
  });

  // ---------------------------------------------------------- places grid

  testWidgets('a found dungeon stands on Entities as a banner, not a tile', (
    tester,
  ) async {
    final pushed = _RouteLog();
    final session = await pumpExplore(
      tester,
      observer: pushed,
      exploration: false,
      dungeonOpen: true,
    );
    final banner = entityTile(EntityId.GRAINERY_ENTRANCE);

    expect(banner, findsOneWidget);
    expect(tester.widget(banner), isA<DungeonBanner>());
    // the node grid is on the Exploration tab
    expect(find.byType(ExploreNodeTile), findsNothing);

    // full width inside the body's margins
    final card = tester.getRect(banner);
    expect(card.left, 16);
    expect(card.width, 1000 - 2 * 16);

    // into the dungeon, as the tile went
    await tester.tap(banner);
    await tester.pump();
    while (tester.takeException() != null) {}
    expect(pushed.names, contains(EntityScreenRouterService.dungeonRouteName));
    expect(
      session.saveGameData.playerData.currentEntityViewId,
      EntityId.GRAINERY_ENTRANCE,
    );

    session.dispose();
  });

  testWidgets('a tap on a banner piece opens the collection log, not the '
      'dungeon', (tester) async {
    final pushed = _RouteLog();
    final session = await pumpExplore(
      tester,
      observer: pushed,
      exploration: false,
      dungeonOpen: true,
    );
    final uniques = DungeonId.GRAINERY.definition.uniques;
    session.inventoryController.devSetEquipmentCount(
      uniques.first.build() as EquipmentItem,
      1,
    );
    await settle(tester);
    pushed.names.clear();

    // collected or not, either opens the log
    for (final id in uniques.take(2)) {
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('dungeon-loot-${id.name}')));
      await tester.pumpAndSettle();
      final log = find.byType(DungeonUniquesList);
      expect(log, findsOneWidget, reason: id.name);
      Navigator.of(tester.element(log)).pop();
      await tester.pumpAndSettle();
    }
    expect(
      pushed.names,
      isNot(contains(EntityScreenRouterService.dungeonRouteName)),
    );

    session.dispose();
  });

  testWidgets('a card in the full uniques list opens that piece', (
    tester,
  ) async {
    final session = await pumpExplore(
      tester,
      exploration: false,
      dungeonOpen: true,
    );
    final wolfDen = DungeonId.WOLF_DEN.definition.uniques;
    final last = wolfDen.last;

    showDungeonUniquesSheet(
      tester.element(find.byType(DungeonBanner)),
      name: 'Wolf Den',
      dungeonId: DungeonId.WOLF_DEN,
      uniques: wolfDen,
      obtainedRarities: session.inventoryController.obtainedRarities,
    );
    await tester.pumpAndSettle();
    final row = find.byKey(ValueKey('dungeon-unique-${last.name}'));
    await tester.scrollUntilVisible(
      row,
      40,
      scrollable: find.descendant(
        of: find.byType(DungeonUniquesList),
        matching: find.byType(Scrollable),
      ),
    );
    // the card's middle, not its icon, which opens the same
    await tester.tap(
      find.descendant(of: row, matching: find.text(last.definition.name)),
    );
    await tester.pumpAndSettle();

    final dialog = find.byType(InfoSheet);
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.text(last.definition.name)),
      findsWidgets,
    );

    session.dispose();
  });

  testWidgets('a running floor marks the banner active, as a tile is', (
    tester,
  ) async {
    final session = await pumpExplore(
      tester,
      exploration: false,
      dungeonOpen: true,
    );
    final bar = find.descendant(
      of: entityTile(EntityId.GRAINERY_ENTRANCE),
      matching: find.byKey(const ValueKey('dungeon-banner-progress')),
    );
    expect(bar, findsNothing);

    expect(session.dungeonController.startSlot(DungeonId.GRAINERY, 0), isTrue);
    await settle(tester);
    expect(bar, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester
          .widget<FillBar>(
            find.descendant(of: bar, matching: find.byType(FillBar)),
          )
          .value,
      closeTo(session.actionTimingController.actionProgress, 1e-9),
    );

    session.actionTimingController.stop();
    await settle(tester);
    expect(bar, findsNothing);

    session.dispose();
  });

  testWidgets('a unique lights on the banner the moment it is collected', (
    tester,
  ) async {
    final session = await pumpExplore(
      tester,
      exploration: false,
      dungeonOpen: true,
    );
    final uniques = DungeonId.GRAINERY.definition.uniques;
    final got = uniques.first;
    Finder checkOn(ItemId id) => find.descendant(
      of: find.byKey(ValueKey('dungeon-loot-${id.name}')),
      matching: find.byKey(const ValueKey('dungeon-loot-check')),
    );

    // one count per piece-and-rarity pair
    final total = uniques.fold(
      0,
      (n, id) =>
          n +
          DungeonId.GRAINERY.definition.dropRaritiesOf(id).length.clamp(1, 99),
    );
    expect(checkOn(got), findsNothing);
    expect(find.text('0/$total'), findsOneWidget);

    final [low, best] = DungeonId.GRAINERY.definition.dropRaritiesOf(got);
    EquipmentItem pieceAt(Rarity r) =>
        (got.build() as EquipmentItem)..quality = r;
    Finder greyOn(ItemId id) => find.descendant(
      of: find.byKey(ValueKey('dungeon-loot-${id.name}')),
      matching: find.byKey(const ValueKey('dungeon-loot-unobtained')),
    );

    // below its best: lit, but not checked
    session.inventoryController.devSetEquipmentCount(pieceAt(low), 1);
    await settle(tester);
    expect(greyOn(got), findsNothing);
    expect(checkOn(got), findsNothing);
    // its first rarity counts already
    expect(find.text('1/$total'), findsOneWidget);

    // at its best: checked
    session.inventoryController.devSetEquipmentCount(pieceAt(best), 1);
    await settle(tester);
    expect(checkOn(got), findsOneWidget);
    expect(find.text('2/$total'), findsOneWidget);

    // gone from the bag, still collected
    session.inventoryController.devSetEquipmentCount(pieceAt(best), 0);
    session.inventoryController.devSetEquipmentCount(pieceAt(low), 0);
    await settle(tester);
    expect(checkOn(got), findsOneWidget);

    session.dispose();
  });

  testWidgets('stations are horizontal cards, two to a row', (tester) async {
    final session = await pumpExplore(tester, exploration: false);
    // the way to light a fire leads; unlit fire slots aren't shown
    const cards = <Object>[
      'light-fire-tile',
      EntityId.ANVIL,
      EntityId.TANNERY,
      EntityId.FARMER,
    ];

    Rect at(Object id) => tester.getRect(
      find.byKey(id is EntityId ? ValueKey(id) : ValueKey(id as String)),
    );
    final rects = [for (final id in cards) at(id)];

    // two equal columns 8 apart inside the body's 16pt margins
    final width = (1000 - 2 * 16 - StationGrid.gap) / 2;
    for (final r in rects) {
      expect(r.width, closeTo(width, 0.01));
      expect(r.height, StationTile.height);
    }
    expect(rects[0].left, 16);
    expect(rects[1].left, closeTo(16 + width + StationGrid.gap, 0.01));
    expect(rects[1].top, rects[0].top);
    expect(rects[2].top, rects[0].bottom + StationGrid.gap);

    // sprite on the left, the name beside it
    final anvil = entityTile(EntityId.ANVIL);
    final name = tester.getRect(
      find.descendant(of: anvil, matching: find.text('Anvil')),
    );
    expect(name.left, greaterThan(rects[1].left + StationTile.spriteSize));

    session.dispose();
  });

  testWidgets('each card names itself and what it is for', (tester) async {
    final semantics = tester.ensureSemantics();
    final session = await pumpExplore(
      tester,
      exploration: false,
      dungeonOpen: true,
    );

    final pond = EntityId.TRANQUIL_POND.definition as FishingEntityDefinition;
    expect(
      find.bySemanticsLabel(RegExp('^${pond.name}, Fishing')),
      findsOneWidget,
    );
    expect(cardText(EntityId.ANVIL, 'Blacksmithing'), findsOneWidget);
    expect(cardText(EntityId.FARMER, 'Buy & sell items'), findsOneWidget);
    expect(cardText(EntityId.GRAINERY_ENTRANCE, 'Dungeon'), findsNothing);

    // a dungeon's banner reads its combat level the way a fight does
    final dungeonLevel = session.worldController.dungeonLevel(
      EntityId.GRAINERY_ENTRANCE.build() as DungeonEntity,
    );
    expect(dungeonLevel, isNotNull);
    expect(
      showsLevel(
        tester,
        EntityId.GRAINERY_ENTRANCE,
        SkillId.ATTACK,
        dungeonLevel!,
      ),
      isTrue,
    );

    semantics.dispose();
    session.dispose();
  });

  testWidgets('without its tool, a tree or the pond wears no lock', (
    tester,
  ) async {
    final session = await pumpExplore(tester, tools: false);

    Finder within(EntityId id, Finder f) =>
        find.descendant(of: entityTile(id), matching: f);

    // the tree keeps its level, no lock, at full strength: a missing tool
    // only shows in the entity window
    final tree = EntityId.TREE.definition as EncounterEntityDefinition;
    expect(within(EntityId.TREE, find.text('Lv ${tree.defence}')), findsOne);
    expect(
      within(EntityId.TREE, find.byIcon(Icons.lock_outline)),
      findsNothing,
    );
    expect(
      find.ancestor(
        of: entityTile(EntityId.TREE),
        matching: find.byType(Opacity),
      ),
      findsNothing,
    );
    expect(within(EntityId.TREE, find.byType(Opacity)), findsNothing);

    // a fight asks for nothing
    expect(
      within(EntityId.CHICKEN, find.byIcon(Icons.lock_outline)),
      findsNothing,
    );

    expect(
      find.descendant(of: pondCard(), matching: find.byType(Opacity)),
      findsNothing,
    );

    // the pond's card carries no lock either
    expect(
      find.descendant(
        of: pondCard(),
        matching: find.byIcon(Icons.lock_outline),
      ),
      findsNothing,
    );

    session.dispose();
  });

  testWidgets('a locked discovery still shows how many are standing', (
    tester,
  ) async {
    final session = await pumpExplore(tester, tools: false);
    final tree = session.worldController
        .viewedZoneEntities()
        .whereType<EncounterEntity>()
        .firstWhere((e) => e.id == EntityId.TREE);

    final pill = tester.widget<CountPill>(
      find.descendant(
        of: entityTile(EntityId.TREE),
        matching: find.byType(CountPill),
      ),
    );
    expect(pill.count, tree.count);

    session.dispose();
  });

  testWidgets('a find flashes the cell it turned up, then fades', (
    tester,
  ) async {
    final session = await pumpExplore(tester, exploration: true);
    final world = session.worldController;
    final node = firstNode(EntityId.CHICKEN);
    Finder flashOn(NodeEntry e) =>
        find.byKey(ValueKey('discovery-flash-${e.key}'));
    const found = NodeEntry(EntityId.CHICKEN);
    const neighbour = NodeEntry(EntityId.CHICKEN, 2);

    expect(flashOn(found), findsNothing);

    world.lastExploreResult = ExploreResult()
      ..node = node
      ..entries.add(found);
    world.exploreSequence++;
    world.refresh();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // the cell found is lit; its neighbour is not
    expect(flashOn(found), findsOneWidget);
    expect(flashOn(neighbour), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(flashOn(found), findsNothing);

    session.dispose();
  });

  testWidgets('a discovery\'s count is a dark pill holding the number alone', (
    tester,
  ) async {
    final session = await pumpExplore(tester);
    final chicken = session.worldController
        .viewedZoneEntities()
        .whereType<CombatEntity>()
        .firstWhere((e) => e.id == EntityId.CHICKEN);
    final pillFinder = find.descendant(
      of: entityTile(EntityId.CHICKEN),
      matching: find.byType(CountPill),
    );

    expect(tester.widget<CountPill>(pillFinder).count, chicken.count);
    expect(tester.getSize(pillFinder).height, 20);
    expect(
      find.descendant(
        of: entityTile(EntityId.CHICKEN),
        matching: find.textContaining('·'),
      ),
      findsNothing,
    );

    session.dispose();
  });

  testWidgets('a fight\'s level is coloured by how it reads against yours', (
    tester,
  ) async {
    final session = await pumpExplore(tester);
    final colors = GameColors.standard;
    Color expected(LevelStanding standing) => switch (standing) {
      LevelStanding.hard => colors.levelHard,
      LevelStanding.even => colors.levelEven,
      LevelStanding.easy => colors.levelEasy,
    };
    final chicken = EntityId.CHICKEN.build() as CombatEntity;
    final level = tester.widget<Text>(
      find.descendant(
        of: find.descendant(
          of: entityTile(EntityId.CHICKEN),
          matching: find.byType(TileCorner),
        ),
        matching: find.text('${chicken.level}'),
      ),
    );
    expect(
      level.style!.color,
      expected(
        LevelStanding.of(
          chicken.level,
          session.playerDataController.getCombatLevel(),
        ),
      ),
    );

    // and runs larger than a node's "Lv N"
    final tree = EntityId.TREE.definition as EncounterEntityDefinition;
    final node = tester.widget<Text>(
      find.descendant(
        of: entityTile(EntityId.TREE),
        matching: find.text('Lv ${tree.defence}'),
      ),
    );
    expect(level.style!.fontSize, 15);
    expect(level.style!.fontSize, greaterThan(node.style!.fontSize!));

    session.dispose();
  });

  testWidgets('a node tile is lit while exploring it, not while farming', (
    tester,
  ) async {
    final session = await pumpExplore(tester, exploration: true);

    Finder barOn(EntityId id) => find.descendant(
      of: nodeTile(id),
      matching: find.byKey(const ValueKey('node-action-progress')),
    );
    expect(find.byKey(const ValueKey('node-action-progress')), findsNothing);

    // chopping the zone's tree is the encounter tile's, not the node tile's
    final zone = session
        .saveGameData
        .worldData
        .zones[session.saveGameData.playerData.currentZoneId]!;
    final tree = zone.discoveredEntities.firstWhere(
      (e) => e.id == EntityId.TREE,
    );
    session.saveGameData.playerData.currentEntityViewId = EntityId.TREE;
    session.encounterController.startEncounterActionFor(
      tree as EncounterEntity,
    );
    await settle(tester);
    expect(barOn(EntityId.TREE), findsNothing);

    // exploring the tree's node lights its tile
    session.worldController.exploreNode(firstNode(EntityId.TREE));
    await settle(tester);
    expect(barOn(EntityId.TREE), findsOneWidget);
    expect(barOn(EntityId.CHICKEN), findsNothing);

    // a paused loop is working nothing
    session.actionTimingController.stop();
    await settle(tester);
    expect(find.byKey(const ValueKey('node-action-progress')), findsNothing);

    session.dispose();
  });

  testWidgets('a dungeon stands locked until the zone is 75% explored', (
    tester,
  ) async {
    final pushed = _RouteLog();
    final session = await pumpExplore(
      tester,
      observer: pushed,
      exploration: false,
    );
    final banner = entityTile(EntityId.GRAINERY_ENTRANCE);
    expect(banner, findsOneWidget);
    expect(tester.widget<DungeonBanner>(banner).locked, isTrue);
    expect(
      find.descendant(
        of: banner,
        matching: find.text(DungeonBanner.lockedHint),
      ),
      findsOneWidget,
    );
    // a tap goes nowhere
    await tester.tap(banner);
    await settle(tester);
    expect(
      pushed.names,
      isNot(contains(EntityScreenRouterService.dungeonRouteName)),
    );

    // every node uncovered is still shut: only a quarter of the way
    final zone = session.saveGameData.worldData.zones[tileZone]!;
    final world = session.saveGameData.worldData;
    for (final n in NodeService.explorable(zone.id)) {
      exploreNodeFully(zone, world, n);
    }
    session.worldController.notifyListeners();
    await settle(tester);
    expect(tester.widget<DungeonBanner>(banner).locked, isTrue);

    // explored to 75%: the same banner, open
    exploreZoneTo(zone, NodeService.dungeonPercent);
    session.worldController.notifyListeners();
    await settle(tester);
    expect(banner, findsOneWidget);
    expect(tester.widget<DungeonBanner>(banner).locked, isFalse);

    session.dispose();
  });

  testWidgets('an unfound dungeon waits off the tab, then stands as a banner', (
    tester,
  ) async {
    final session = await pumpExplore(
      tester,
      zoneId: ZoneId.SOUTHWOOD_FOREST,
      exploration: false,
    );

    expect(entityTile(EntityId.GOBLIN_CAMP), findsNothing);
    expect(
      find.byKey(
        ValueKey('undiscovered-${EntityId.GOBLIN_CAMP.definition.name}'),
      ),
      findsNothing,
    );

    final zone = session.saveGameData.worldData.zones[ZoneId.SOUTHWOOD_FOREST]!;
    zone.discoveredEntities.add(EntityId.GOBLIN_CAMP.build());
    session.worldController.notifyListeners();
    await settle(tester);
    final camp = entityTile(EntityId.GOBLIN_CAMP);
    expect(camp, findsOneWidget);
    expect(tester.widget(camp), isA<DungeonBanner>());

    session.dispose();
  });

  group('a town', () {
    testWidgets('lists its stations and shops, with no tabs', (tester) async {
      final session = await pumpExplore(tester, zoneId: ZoneId.SOUTH_HAVEN);

      expect(find.byType(SegmentedTabs<Object>), findsNothing);
      expect(find.text('Entities'), findsNothing);
      expect(find.text('Info'), findsNothing);
      expect(find.text('DISCOVERED'), findsNothing);

      final stations = find.text('STATIONS');
      final shops = find.text('SHOPS');
      expect(stations, findsOneWidget);
      expect(shops, findsOneWidget);
      final anvil = tester.getRect(entityTile(EntityId.ANVIL));
      final post = tester.getRect(entityTile(EntityId.TRADING_POST));
      expect(tester.getRect(stations).bottom, lessThan(anvil.top));
      expect(anvil.bottom, lessThan(tester.getRect(shops).top));
      expect(tester.getRect(shops).bottom, lessThan(post.top));
      expect(
        tester.widget(entityTile(EntityId.TRADING_POST)),
        isA<StationTile>(),
      );
      expect(find.text('Town · nothing to explore here'), findsOneWidget);

      session.dispose();
    });

    testWidgets('offers the road, not an explore', (tester) async {
      // the zone screen's dock is off in the app for now; on, a town's is
      // the road
      ExploreScreen.actionDockEnabled = true;
      addTearDown(() => ExploreScreen.actionDockEnabled = false);
      final session = await pumpExplore(tester, zoneId: ZoneId.SOUTH_HAVEN);

      expect(find.byKey(const ValueKey('explore-row')), findsNothing);
      expect(find.byKey(const ValueKey('travel-row')), findsOneWidget);
      final button = tester.widget<MomentumPrimaryButton>(
        find.byType(MomentumPrimaryButton),
      );
      expect(button.label, 'Travel');
      expect(button.color, GameColors.travelColor);
      // standing in it with nowhere picked, there is nothing to walk yet
      expect(button.enabled, isFalse);

      session.dispose();
    });
  });

  group('picking a node', () {
    testWidgets('with nothing picked, the dock waits and the grid says so', (
      tester,
    ) async {
      final session = await pumpExplore(tester, exploration: true);
      final world = session.worldController;
      expect(world.pickedNode(world.viewedZoneId), isNull);
      expect(find.byType(ActionOrTravelButton), findsNothing);
      expect(find.byKey(const ValueKey('explore-pick-hint')), findsOneWidget);
      expect(
        world.nodeViews(world.viewedZoneId).where((v) => v.selected),
        isEmpty,
      );

      final cellar = find.byKey(const ValueKey('node-SOUTHGLEN_ROOT_CELLAR'));
      await tester.ensureVisible(cellar);
      await settle(tester);
      await tester.tap(cellar);
      await settle(tester);
      expect(
        world.pickedNode(world.viewedZoneId),
        NodeId.SOUTHGLEN_ROOT_CELLAR,
      );
      expect(find.byType(ActionOrTravelButton), findsOneWidget);
      expect(find.byKey(const ValueKey('explore-pick-hint')), findsNothing);
      session.dispose();
    });

    testWidgets('a node picked before is selected on coming back', (
      tester,
    ) async {
      final session = await pumpExplore(tester, exploration: true);
      final world = session.worldController;
      world.selectNode(NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      await settle(tester);
      final selected = world
          .nodeViews(world.viewedZoneId)
          .where((v) => v.selected)
          .map((v) => v.node);
      expect(selected, [NodeId.SOUTHGLEN_FIELDSTONE_QUARRY]);
      expect(find.byType(ActionOrTravelButton), findsOneWidget);
      session.dispose();
    });

    testWidgets('the detail sheet counts discoveries against the cap', (
      tester,
    ) async {
      final session = await pumpExplore(tester, exploration: true);
      final world = session.worldController;
      world.selectNode(firstNode(EntityId.CHICKEN));
      await settle(tester);
      final tile = nodeTile(EntityId.CHICKEN);
      await tester.ensureVisible(tile);
      await settle(tester);
      await tester.tap(tile);
      await tester.pump(const Duration(seconds: 1));
      final row = find.byKey(const ValueKey('node-detail-discoveries-CHICKEN'));
      expect(row, findsOneWidget);
      expect(
        tester.widget<Text>(row).data,
        startsWith('1 / ${NodeState.discoveryCap} discoveries'),
      );
      session.dispose();
    });
  });

  group('new finds', () {
    testWidgets('an uncovered entity wears a new dot, and so does the tab', (
      tester,
    ) async {
      final pushed = _RouteLog();
      final session = await pumpExplore(tester, observer: pushed);
      final world = session.worldController;
      final zone = session.saveGameData.worldData.zones[tileZone]!;
      expect(zone.unseenFinds, contains(EntityId.CHICKEN));
      expect(
        find.descendant(
          of: entityTile(EntityId.CHICKEN),
          matching: find.byKey(const ValueKey('new-dot-CHICKEN')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('zone-tabs')),
          matching: find.byKey(const ValueKey('tab-new-dot')),
        ),
        findsOneWidget,
      );

      // opening it clears its dot; the tab keeps one while the tree is new
      world.markFindSeen(tileZone, EntityId.CHICKEN);
      await settle(tester);
      expect(find.byKey(const ValueKey('new-dot-CHICKEN')), findsNothing);
      expect(find.byKey(const ValueKey('new-dot-TREE')), findsOneWidget);
      expect(find.byKey(const ValueKey('tab-new-dot')), findsOneWidget);

      world.markFindSeen(tileZone, EntityId.TREE);
      await settle(tester);
      expect(find.byKey(const ValueKey('tab-new-dot')), findsNothing);
      session.dispose();
    });

    testWidgets('tapping a new entity\'s tile clears its dot', (tester) async {
      final opened = <EntityId>[];
      final opener = EntityOpener()..attach((e, _) => opened.add(e));
      final session = await pumpExplore(tester, opener: opener);
      final zone = session.saveGameData.worldData.zones[tileZone]!;
      final tile = entityTile(EntityId.CHICKEN);
      await tester.ensureVisible(tile);
      await settle(tester);
      await tester.tap(tile);
      await settle(tester);
      expect(opened, [EntityId.CHICKEN]);
      expect(zone.unseenFinds, isNot(contains(EntityId.CHICKEN)));
      expect(find.byKey(const ValueKey('new-dot-CHICKEN')), findsNothing);
      session.dispose();
    });
  });

  group('explore encounters', () {
    testWidgets('no target picker sits beside the Explore button', (
      tester,
    ) async {
      final session = await pumpExplore(tester, exploration: true);
      expect(
        find.byKey(const ValueKey('explore-target-picker-button')),
        findsNothing,
      );
      session.dispose();
    });

    testWidgets("Explore explores the selected node, keeping the pick", (
      tester,
    ) async {
      final session = await pumpExplore(tester, exploration: true);
      final world = session.worldController;
      final zone = session.saveGameData.worldData.zones[world.viewedZoneId]!;
      world.selectNode(NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      await settle(tester);
      await tester.tap(find.byType(ActionOrTravelButton));
      await settle(tester);
      expect(zone.pickedTarget, 'node:SOUTHGLEN_FIELDSTONE_QUARRY');
      expect(world.selectedNode(zone.id), NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      expect(world.isExploringViewed(), isTrue);
      session.actionTimingController.stop();
      session.dispose();
    });

    testWidgets(
      'a node above your Exploration wears a lock and opens nothing',
      (tester) async {
        final pushed = _RouteLog();
        final session = await pumpExplore(
          tester,
          exploration: true,
          observer: pushed,
          nested: true,
        );
        final locked = find.byKey(
          const ValueKey('node-locked-SOUTHGLEN_NORTH_PASTURE'),
        );
        expect(locked, findsOneWidget);
        expect(
          find.descendant(
            of: locked,
            matching: find.byKey(const ValueKey('node-lock')),
          ),
          findsOneWidget,
        );
        pushed.names.clear();
        await tester.ensureVisible(locked);
        await tester.tap(locked, warnIfMissed: false);
        await tester.longPress(locked, warnIfMissed: false);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const ValueKey('node-detail-body')), findsNothing);
        expect(
          session.worldController.selectedNode(tileZone),
          isNot(NodeId.SOUTHGLEN_NORTH_PASTURE),
        );
        session.dispose();
      },
    );
  });
}

/// The names of the routes pushed, in order.
class _RouteLog extends NavigatorObserver {
  final names = <String?>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      names.add(route.settings.name);
}
