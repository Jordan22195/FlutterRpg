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
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/screens/explore_node_screen.dart';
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
import 'package:rpg/widgets/progress_bars.dart';
import 'package:rpg/data/explore_target.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/services/path_discovery_service.dart';
import 'support/gathering_tools.dart';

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

  /// [id]'s tile on the Explore tab: a node entity's first node in the zone
  /// on screen (nodes are the grid's tiles now — design/EXPLORATION_NODES.md),
  /// and anything else — a station, a banner — under its own id.
  Finder entityTile(Object id) {
    if (id is EntityId) {
      for (final n in NodeId.inZone(tileZone)) {
        if (n.definition.feeds(id) && !NodeService.isDungeon(n)) {
          return find.byKey(ValueKey('node-${firstNode(id).name}'));
        }
      }
      return find.byKey(ValueKey<EntityId>(id));
    }
    return find.byKey(ValueKey(id));
  }

  /// The pond's card in the Farm section: fishing sits with the farms.
  Finder pondCard() => find.byKey(const ValueKey('farm-TRANQUIL_POND'));

  /// Finds [entity]'s first node in [zone], as exploring would, and
  /// explores it until its bar reveals [entity] (still at node level 1).
  void discoverNode(GameSession session, Zone zone, EntityId entity) {
    final nodes = NodeService();
    final world = session.saveGameData.worldData;
    final node = firstNode(entity);
    for (final t in nodes.targets(zone, world, 999)) {
      if (t.node == node && t.kind == ExploreTargetKind.discover) {
        nodes.applyDamage(zone, world, t, t.maxHp, DateTime.now());
        break;
      }
    }
    while (!nodes.isUnlocked(node, entity, state: zone.nodes[node])) {
      final t = nodes.nodeTarget(zone, node);
      if (t == null) return;
      nodes.applyDamage(zone, world, t, t.maxHp, DateTime.now());
    }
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
    // opens on the Exploration tab, where the node tiles are; Entities
    // (the farm, stations and dungeons) otherwise
    bool exploration = true,
    // finds and fully explores every node in the zone, which opens its
    // dungeon
    bool dungeonOpen = false,
  }) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    if (tools) equipGatheringTools(save);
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
      final nodes = NodeService();
      final world = session.saveGameData.worldData;
      for (final t in nodes.targets(zone, world, 999)) {
        if (t.kind != ExploreTargetKind.discover) continue;
        nodes.applyDamage(zone, world, t, t.maxHp, DateTime.now());
      }
      // and every one explored through its first bar
      for (final n in NodeId.inZone(zone.id)) {
        while (!NodeService.isCompleted(zone, n)) {
          final t = nodes.nodeTarget(zone, n);
          if (t == null) break;
          nodes.applyDamage(zone, world, t, t.maxHp, DateTime.now());
        }
      }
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
        ],
        child: MaterialApp(
          navigatorObservers: [?observer],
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
    final tab = find.text('Exploration');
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
    // every node found: exploring's way of standing a zone's table in it
    final nodes = NodeService();
    for (final t in nodes.targets(zone, session.saveGameData.worldData, 999)) {
      if (t.kind != ExploreTargetKind.discover) continue;
      nodes.applyDamage(
        zone,
        session.saveGameData.worldData,
        t,
        t.maxHp,
        DateTime.now(),
      );
    }
    // each node's bar unlocks the entity it is drawn as, so the zone's
    // whole table stands (one node per entity), every node still level 1
    for (final n in NodeId.inZone(zone.id)) {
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

    await tester.tap(find.text('Entities'));
    await settle(tester);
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
    expect(find.byType(NodeTile), findsNothing);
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
    // the rest stand as rumours: a silhouette and "? ? ?", never a name
    expect(find.text('? ? ?'), findsWidgets);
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
    'the discovered count fills in the zone colour, and says when complete',
    (tester) async {
      final session = await pumpExplore(tester);
      // every node in the meadow, plus its roads
      final total =
          NodeId.inZone(tileZone).length +
          ZoneTravelGraph.neighbours(tileZone).length;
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

      // the chicken's node and the tree's
      expect(count(), '2 / $total');
      expect(bar().filled, 2);
      expect(bar().total, total);
      expect(bar().foregroundColor, progress());

      await discoverAll(tester, session);
      expect(count(), '$total / $total · Complete');
      expect(bar().value, 1);
      expect(bar().foregroundColor, progress());
      expect(
        tester.widget<Text>(find.text('PLACES FOUND')).style!.color,
        progress(),
      );

      session.dispose();
    },
  );

  testWidgets('with nothing found, an empty panel nudges you to explore', (
    tester,
  ) async {
    final session = await pumpExplore(tester);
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

    // every node in the meadow, plus its roads
    final total =
        NodeId.inZone(tileZone).length +
        ZoneTravelGraph.neighbours(tileZone).length;
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('discovered-count')))
          .textSpan!
          .toPlainText(),
      '0 / $total',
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
    // the chicken's node is back to a rumour: no name on it
    expect(
      find.descendant(
        of: entityTile(EntityId.CHICKEN),
        matching: find.text(firstNode(EntityId.CHICKEN).definition.name),
      ),
      findsNothing,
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

  testWidgets('discoveries cluster by kind, fights easiest first', (
    tester,
  ) async {
    final session = await pumpExplore(tester);
    await discoverAll(tester, session);
    final zone = session.worldController.viewedZoneDefinition();
    final ids = [
      for (final e in zone.discoverableEntities)
        if (e.id.build() is EncounterEntity &&
            NodeId.inZone(tileZone).any((n) => n.definition.entity == e.id))
          e.id,
    ];

    // the order the tiles sit in: row by row, left to right
    List<EntityId> onScreen() =>
        ids.where((id) => entityTile(id).evaluate().isNotEmpty).toList()
          ..sort((a, b) {
            final pa = tester.getTopLeft(entityTile(a));
            final pb = tester.getTopLeft(entityTile(b));
            final byRow = pa.dy.compareTo(pb.dy);
            return byRow != 0 ? byRow : pa.dx.compareTo(pb.dx);
          });

    // combat first, then the gathering skills in skill order, in the
    // zone's own table order within a kind
    int rank(EntityId id) {
      final e = id.build();
      if (e is CombatEntity) return -1;
      return (e as EncounterEntity).entityType.index;
    }

    int combatLevel(EntityId id) {
      final e = id.build();
      return e is CombatEntity ? e.level : 0;
    }

    final expected = List.of(ids)
      ..sort((a, b) {
        final byKind = rank(a).compareTo(rank(b));
        if (byKind != 0) return byKind;
        final byLevel = combatLevel(a).compareTo(combatLevel(b));
        if (byLevel != 0) return byLevel;
        return ids.indexOf(a).compareTo(ids.indexOf(b));
      });
    expect(onScreen(), expected);

    session.dispose();
  });

  testWidgets('discoveries are horizontal tiles, two to a row', (tester) async {
    final session = await pumpExplore(tester);

    final width = (1000 - 2 * 16 - StationGrid.gap) / 2;
    for (final id in [EntityId.CHICKEN, EntityId.TREE]) {
      final tile = entityTile(id);
      final rect = tester.getRect(tile);
      expect(rect.width, closeTo(width, 0.01), reason: '$id');
      expect(rect.height, StationTile.height, reason: '$id');

      // the sprite on the left, the name beside it over the level corner,
      // and the count pill at the right edge
      final name = tester.getRect(
        find.descendant(
          of: tile,
          matching: find.text(firstNode(id).definition.name),
        ),
      );
      final sprite = tester.getRect(
        find.descendant(
          of: tile,
          matching: find.byKey(const ValueKey('zone-entity-sprite')),
        ),
      );
      expect(sprite.width, StationTile.spriteSize);
      expect(name.left, greaterThan(sprite.right));
      final corner = tester.getRect(
        find.descendant(of: tile, matching: find.byType(TileCorner)),
      );
      expect(corner.top, greaterThanOrEqualTo(name.bottom));
      expect(corner.left, closeTo(name.left, 1));
      final pill = tester.getRect(
        find.descendant(of: tile, matching: find.byType(CountPill)),
      );
      expect(pill.left, greaterThan(name.left));
      expect(pill.center.dx, greaterThan(rect.center.dx));
    }
    // two to a row
    final tiles = find
        .descendant(
          of: find.byType(StationGrid),
          matching: find.byType(NodeTile),
        )
        .evaluate()
        .map((e) => tester.getRect(find.byWidget(e.widget)))
        .toList();
    expect(tiles.length, greaterThanOrEqualTo(3));
    expect(tiles[1].top, tiles[0].top);
    expect(tiles[2].top, greaterThan(tiles[0].top));

    session.dispose();
  });

  testWidgets('a found node opens its explore encounter, not its farm', (
    tester,
  ) async {
    final session = await pumpExplore(tester, nested: true);
    final node = firstNode(EntityId.CHICKEN);
    final zone = session
        .saveGameData
        .worldData
        .zones[session.worldController.viewedZoneId]!;

    await tester.ensureVisible(entityTile(EntityId.CHICKEN));
    await tester.tap(entityTile(EntityId.CHICKEN));
    await tester.pumpAndSettle();

    // the node's stats sit in the Info tab, with the hit chance; its
    // entity stands in full, and Explore is live
    expect(find.byKey(const ValueKey('explore-node-stats')), findsNothing);
    await tester.ensureVisible(find.text('Info'));
    await tester.tap(find.text('Info'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-node-stats')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('explore-node-explores-left')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('explore-node-silhouette')), findsNothing);
    expect(find.text(node.definition.name), findsWidgets);
    final button = tester.widget<ActionOrTravelButton>(
      find.byType(ActionOrTravelButton).last,
    );
    expect(button.enabled, isTrue);

    // Explore picks the node to stock, and stays on it
    await tester.tap(find.byType(ActionOrTravelButton).last);
    await settle(tester);
    expect(zone.pickedTarget, 'node:${node.name}');
    expect(
      session.worldController.exploreTarget(zone.id)?.kind,
      ExploreTargetKind.explore,
    );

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
    expect(find.byType(NodeTile), findsNothing);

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

  testWidgets('a tap on a banner piece opens its details, not the dungeon', (
    tester,
  ) async {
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

    // collected or not, either opens
    for (final id in uniques.take(2)) {
      // to mid-screen, clear of the pinned header and tabs
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('dungeon-loot-${id.name}')));
      await tester.pumpAndSettle();
      final dialog = find.byType(Dialog);
      expect(dialog, findsOneWidget, reason: id.name);
      expect(
        find.descendant(of: dialog, matching: find.text(id.definition.name)),
        findsWidgets,
        reason: id.name,
      );
      Navigator.of(tester.element(dialog)).pop();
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

    final dialog = find.byType(Dialog);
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

    expect(checkOn(got), findsNothing);
    expect(find.text('0/${uniques.length}'), findsOneWidget);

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
    expect(find.text('0/${uniques.length}'), findsOneWidget);

    // at its best: checked
    session.inventoryController.devSetEquipmentCount(pieceAt(best), 1);
    await settle(tester);
    expect(checkOn(got), findsOneWidget);
    expect(find.text('1/${uniques.length}'), findsOneWidget);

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

    await tester.tap(find.text('Entities'));
    await settle(tester);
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

  testWidgets('a find flashes the tile it turned up, then fades', (
    tester,
  ) async {
    final session = await pumpExplore(tester);
    final world = session.worldController;

    double flashAlpha(EntityId id) {
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byKey(ValueKey('node-flash-${firstNode(id).name}')),
          matching: find.byKey(const ValueKey('find-flash')),
        ),
      );
      return ((box.decoration as BoxDecoration).color ?? Colors.transparent).a;
    }

    expect(flashAlpha(EntityId.TREE), 0);

    world.lastFoundEntityIds = {EntityId.TREE};
    world.lastFoundAt = DateTime.now();
    world.exploreFindSequence++;
    world.refresh();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // the tile found is lit; its neighbour is not
    expect(flashAlpha(EntityId.TREE), greaterThan(0));
    expect(flashAlpha(EntityId.CHICKEN), 0);

    await tester.pump(const Duration(seconds: 1));
    expect(flashAlpha(EntityId.TREE), 0);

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
    final session = await pumpExplore(tester);

    Finder barOn(EntityId id) => find.descendant(
      of: entityTile(id),
      matching: find.byKey(const ValueKey('station-card-progress')),
    );
    expect(find.byKey(const ValueKey('station-card-progress')), findsNothing);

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
    expect(find.byKey(const ValueKey('station-card-progress')), findsNothing);

    session.dispose();
  });

  testWidgets('a dungeon stands locked until every node is fully explored', (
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
      find.descendant(of: banner, matching: find.text('Explore every node')),
      findsOneWidget,
    );
    // a tap goes nowhere
    await tester.tap(banner);
    await settle(tester);
    expect(
      pushed.names,
      isNot(contains(EntityScreenRouterService.dungeonRouteName)),
    );

    // every node explored through its bar: the same banner, open
    final zone = session.saveGameData.worldData.zones[tileZone]!;
    final nodes = NodeService();
    final world = session.saveGameData.worldData;
    for (final t in nodes.targets(zone, world, 999)) {
      if (t.kind != ExploreTargetKind.discover) continue;
      nodes.applyDamage(zone, world, t, t.maxHp, DateTime.now());
    }
    for (final n in NodeId.inZone(zone.id)) {
      while (!NodeService.isCompleted(zone, n)) {
        final t = nodes.nodeTarget(zone, n);
        if (t == null) break;
        nodes.applyDamage(zone, world, t, t.maxHp, DateTime.now());
      }
    }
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

  group('explore encounters', () {
    testWidgets('no target picker sits beside the Explore button', (
      tester,
    ) async {
      final session = await pumpExplore(tester);
      expect(
        find.byKey(const ValueKey('explore-target-picker-button')),
        findsNothing,
      );
      session.dispose();
    });

    testWidgets("the zone's Explore explores the zone, dropping a pick", (
      tester,
    ) async {
      final session = await pumpExplore(tester);
      final world = session.worldController;
      final zone = session.saveGameData.worldData.zones[world.viewedZoneId]!;
      zone.pickedTarget = 'node:SOUTHGLEN_FIELDSTONE_QUARRY';
      await tester.tap(find.byType(ActionOrTravelButton));
      await settle(tester);
      expect(zone.pickedTarget, isNull);
      expect(world.isExploringZoneViewed(), isTrue);
      session.dispose();
    });

    testWidgets('an explore bar fills as it is explored, not drains', (
      tester,
    ) async {
      final session = await pumpExplore(tester, nested: true);
      final world = session.worldController;
      final zone = session.saveGameData.worldData.zones[world.viewedZoneId]!;
      const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
      final hp = NodeService().discoveryHp(loft);
      zone.nodes.putIfAbsent(loft, () => NodeState()).damage = hp ~/ 4;
      final tile = find.byKey(const ValueKey('node-SOUTHGLEN_ROOT_CELLAR'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      final count = find.text('${hp ~/ 4} / $hp');
      expect(count, findsOneWidget);
      final bar = tester.widget<FillBar>(
        find.ancestor(of: count, matching: find.byType(FillBar)),
      );
      expect(bar.value, closeTo(0.25, 0.02));
      session.dispose();
    });

    testWidgets('a rumour opens on the gathering screen, and picks there', (
      tester,
    ) async {
      final session = await pumpExplore(tester, nested: true);
      final world = session.worldController;
      final zone = session.saveGameData.worldData.zones[world.viewedZoneId]!;
      final tile = find.byKey(const ValueKey('node-SOUTHGLEN_ROOT_CELLAR'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      // the shared gathering layout: the stage, the target's row, yours
      expect(find.byKey(const ValueKey('explore-node-stage')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('explore-node-silhouette')),
        findsOneWidget,
      );
      // what it grows that was never seen stands as a "?", as on its tile
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('explore-node-stage')),
          matching: find.byKey(const ValueKey('node-find-unknown')),
        ),
        findsWidgets,
      );
      expect(find.text('Target'), findsOneWidget);
      expect(find.text('You'), findsOneWidget);
      expect(find.text('? ? ?'), findsWidgets);
      // its own button picks it
      await tester.tap(find.byType(ActionOrTravelButton).last);
      await settle(tester);
      expect(zone.pickedTarget, 'node:SOUTHGLEN_ROOT_CELLAR');
      session.dispose();
    });

    testWidgets(
      'a node above your Exploration wears a lock and opens nothing',
      (tester) async {
        final pushed = _RouteLog();
        final session = await pumpExplore(
          tester,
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
        await tester.pumpAndSettle();
        expect(pushed.names, isNot(contains(ExploreNodeScreen.routeName)));
        expect(find.byKey(const ValueKey('explore-node-stage')), findsNothing);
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
