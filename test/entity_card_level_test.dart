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
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/services/entity_screen_router_service.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/level_standing.dart';
import 'package:rpg/theme/game_colors.dart';
import 'package:rpg/widgets/segmented_tabs.dart';
import 'package:rpg/widgets/fill_bar.dart';
import 'package:rpg/widgets/place_tile.dart';
import 'package:rpg/widgets/primary_button.dart';
import 'package:rpg/widgets/station_card.dart';
import 'package:rpg/widgets/zone_entity_tile.dart';
import 'package:rpg/widgets/dungeon_banner.dart';
import 'package:rpg/widgets/icon_renderer.dart';
import 'package:rpg/widgets/progress_bars.dart';
import 'support/gathering_tools.dart';

/// A zone card says how hard the thing is, not what skill it trains — the
/// frame's tint and the filter chips already carry the kind. A combat
/// entity's meta line leads with its level ("Lv 3 · 1.57k"); a gathering
/// node's with the defence its skill is rolled against.
void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// The meta line on [id]'s card, when it leads with level [level].
  /// [id]'s tile reads [level] beside [skill]'s icon.
  bool showsLevel(WidgetTester tester, EntityId id, SkillId skill, int level) {
    final tile = find.byKey(ValueKey(id));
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
      find.descendant(of: find.byKey(ValueKey(id)), matching: find.text(text));

  /// [tools] equips the starter axe, pickaxe and rod, so trees, ore and
  /// the pond read as workable; off, they read as locked.
  Future<GameSession> pumpExplore(
    WidgetTester tester, {
    bool tools = true,
    // stands the player in another zone; the starting one by default
    ZoneId? zoneId,
    NavigatorObserver? observer,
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
    final zone = save.worldData.zones[save.playerData.currentZoneId]!;
    zone.discoveredEntities.add(EntityId.CHICKEN.build() as EncounterEntity);
    zone.discoveredEntities.add(EntityId.TREE.build() as EncounterEntity);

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
          home: const Scaffold(body: ExploreScreen()),
        ),
      ),
    );
    await settle(tester);

    return session;
  }

  /// Stands everything the starting zone's table holds in it, as if every
  /// discovery had been found.
  Future<void> discoverAll(WidgetTester tester, GameSession session) async {
    final zone = session
        .saveGameData
        .worldData
        .zones[session.worldController.viewedZoneId]!;
    final standing = {for (final e in zone.discoveredEntities) e.id};
    for (final d
        in session.worldController
            .viewedZoneDefinition()
            .discoverableEntities) {
      if (standing.contains(d.id)) continue;
      final e = d.id.build();
      zone.discoveredEntities.add(e);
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

    // the pond is a discovery too, with the level it asks for and no count
    final pond = EntityId.TRANQUIL_POND.definition as FishingEntityDefinition;
    expect(
      cardText(EntityId.TRANQUIL_POND, 'Lv ${pond.requiredLevel}'),
      findsOneWidget,
    );
    expect(cardText(EntityId.TRANQUIL_POND, 'Fishing'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey(EntityId.TRANQUIL_POND)),
        matching: find.byType(CountPill),
      ),
      findsNothing,
    );
    expect(
      tester.widget(find.byKey(const ValueKey(EntityId.TRANQUIL_POND))),
      isA<ZoneEntityTile>(),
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

  testWidgets('stations and shops sit in their own section over the finds', (
    tester,
  ) async {
    final session = await pumpExplore(tester);

    final stations = find.text('STATIONS & SHOPS');
    final discovered = find.text('DISCOVERED');
    expect(stations, findsOneWidget);
    expect(discovered, findsOneWidget);
    // the always-there places are cards; nothing says they always are
    for (final id in [EntityId.ANVIL, EntityId.TANNERY, EntityId.FARMER]) {
      expect(
        tester.widget(find.byKey(ValueKey(id))),
        isA<StationCard>(),
        reason: '$id',
      );
    }
    expect(find.text('Always here'), findsNothing);
    expect(find.text('SHOP'), findsNothing);
    // stations, then the discovered heading, then what exploring turned up
    final anvil = tester.getRect(find.byKey(const ValueKey(EntityId.ANVIL)));
    final heading = tester.getRect(discovered);
    final chicken = tester.getRect(
      find.byKey(const ValueKey(EntityId.CHICKEN)),
    );
    expect(tester.getRect(stations).bottom, lessThan(anvil.top));
    expect(anvil.bottom, lessThan(heading.top));
    expect(heading.bottom, lessThan(chicken.top));
    // the pond is a find, not a station
    expect(
      find.descendant(
        of: find.byType(PlaceGrid),
        matching: find.byKey(const ValueKey(EntityId.TRANQUIL_POND)),
      ),
      findsOneWidget,
    );

    session.dispose();
  });

  testWidgets('no row carries a coloured stripe down its edge', (tester) async {
    final session = await pumpExplore(tester);

    Finder stripe(EntityId id) => find.descendant(
      of: find.byKey(ValueKey(id)),
      matching: find.byWidgetPredicate(
        (w) => w is Positioned && w.width == 4 && w.child is ColoredBox,
      ),
    );
    expect(stripe(EntityId.ANVIL), findsNothing);
    expect(stripe(EntityId.CHICKEN), findsNothing);
    expect(stripe(EntityId.TREE), findsNothing);

    session.dispose();
  });

  testWidgets('only what has been found is on the Entities tab', (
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

    expect(find.byKey(const ValueKey(EntityId.CHICKEN)), findsOneWidget);
    expect(find.byKey(const ValueKey(EntityId.TREE)), findsOneWidget);
    // the rest wait in the Info tab: no blurred or locked cards here
    for (final id in unfound) {
      expect(find.byKey(ValueKey(id)), findsNothing, reason: '$id');
    }
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('undiscovered-'),
      ),
      findsNothing,
    );
    expect(find.byIcon(Icons.lock), findsNothing);

    session.dispose();
  });

  testWidgets('the discovered count fills gold, and green once complete', (
    tester,
  ) async {
    final session = await pumpExplore(tester);
    // the table, plus the pond and the dungeon, plus the meadow's one road
    final total =
        session.worldController
            .viewedZoneDefinition()
            .discoverableEntities
            .length +
        3;
    Text count() =>
        tester.widget<Text>(find.byKey(const ValueKey('discovered-count')));
    FillBar bar() =>
        tester.widget<FillBar>(find.byKey(const ValueKey('discovered-bar')));

    // the chicken and the tree, and the pond and dungeon that are always
    // there
    expect(count().data, '4 / $total');
    expect(count().style!.color, GameColors.standard.exploration);
    expect(bar().value, closeTo(4 / total, 1e-9));
    expect(bar().foregroundColor, GameColors.standard.exploration);

    await discoverAll(tester, session);
    expect(count().data, '$total / $total · Complete');
    expect(count().style!.color, GameColors.discoveriesComplete);
    expect(bar().value, 1);
    expect(bar().foregroundColor, GameColors.discoveriesComplete);
    expect(
      tester.widget<Text>(find.text('DISCOVERED')).style!.color,
      GameColors.discoveriesComplete,
    );

    session.dispose();
  });

  testWidgets('with nothing found, an empty panel nudges you to explore', (
    tester,
  ) async {
    final session = await pumpExplore(tester);
    final zone = session
        .saveGameData
        .worldData
        .zones[session.worldController.viewedZoneId]!;
    zone.discoveredEntities.removeWhere(
      (e) => e.id == EntityId.CHICKEN || e.id == EntityId.TREE,
    );
    session.worldController.refresh();
    await settle(tester);

    // the table, plus the pond and the dungeon, plus the meadow's one road
    final total =
        session.worldController
            .viewedZoneDefinition()
            .discoverableEntities
            .length +
        3;
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('discovered-count'))).data,
      '2 / $total',
    );
    // the pond and the dungeon aren't finds: the count stays grey
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('discovered-count')))
          .style!
          .color,
      isNot(GameColors.standard.exploration),
    );
    expect(find.byKey(const ValueKey('nothing-found')), findsOneWidget);
    expect(find.text('Nothing found yet'), findsOneWidget);
    expect(find.byKey(const ValueKey(EntityId.CHICKEN)), findsNothing);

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
        if (e.id.build() is EncounterEntity) e.id,
    ];

    // the order the tiles sit in: row by row, left to right
    List<EntityId> onScreen() =>
        ids
            .where((id) => find.byKey(ValueKey(id)).evaluate().isNotEmpty)
            .toList()
          ..sort((a, b) {
            final pa = tester.getTopLeft(find.byKey(ValueKey(a)));
            final pb = tester.getTopLeft(find.byKey(ValueKey(b)));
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

  testWidgets('discoveries are a 3-column grid, their words along the foot', (
    tester,
  ) async {
    final session = await pumpExplore(tester);

    final width = (1000 - 2 * 16 - 2 * 10) / 3;
    for (final id in [EntityId.CHICKEN, EntityId.TREE]) {
      final tile = find.byKey(ValueKey(id));
      final rect = tester.getRect(tile);
      expect(rect.width, closeTo(width, 0.01), reason: '$id');
      expect(rect.height, ZoneEntityTile.height, reason: '$id');

      // the sprite large across the top, the name under it
      final name = tester.getRect(
        find.descendant(of: tile, matching: find.text(id.definition.name)),
      );
      final sprite = tester.getRect(
        find.descendant(
          of: tile,
          matching: find.byKey(const ValueKey('zone-entity-sprite')),
        ),
      );
      expect(sprite.width, ZoneEntityTile.spriteSize);
      expect(name.top, greaterThanOrEqualTo(sprite.bottom));
      expect(name.center.dx, closeTo(rect.center.dx, 1));
      expect(sprite.center.dx, closeTo(rect.center.dx, 1));

      // then the level and the count pill side by side, centred together
      // under the name
      final pill = tester.getRect(
        find.descendant(of: tile, matching: find.byType(CountPill)),
      );
      expect(pill.center.dx, greaterThan(rect.center.dx));
      expect(pill.top, greaterThanOrEqualTo(name.bottom));
      final corner = tester.getRect(
        find.descendant(of: tile, matching: find.byType(TileCorner)),
      );
      expect(corner.center.dx, lessThan(rect.center.dx));
      expect(corner.top, greaterThanOrEqualTo(name.bottom));
      expect(name.top, greaterThan(rect.center.dy));
      expect(corner.right, lessThan(pill.left));
      expect((corner.left + pill.right) / 2, closeTo(rect.center.dx, 1));
    }
    // three to a row
    final chicken = tester.getRect(
      find.byKey(const ValueKey(EntityId.CHICKEN)),
    );
    final tree = tester.getRect(find.byKey(const ValueKey(EntityId.TREE)));
    expect(tree.top, chicken.top);

    session.dispose();
  });

  testWidgets('a long press on a discovery opens its details', (tester) async {
    final session = await pumpExplore(tester);

    await tester.longPress(find.byKey(const ValueKey(EntityId.CHICKEN)));
    await settle(tester);

    expect(find.byType(AlertDialog), findsOneWidget);

    session.dispose();
  });

  // ---------------------------------------------------------- places grid

  testWidgets('a found dungeon stands over the grid as a banner, not a tile', (
    tester,
  ) async {
    final pushed = _RouteLog();
    final session = await pumpExplore(tester, observer: pushed);
    final banner = find.byKey(const ValueKey(EntityId.GRAINERY_ENTRANCE));

    expect(banner, findsOneWidget);
    expect(tester.widget(banner), isA<DungeonBanner>());
    expect(
      find.descendant(of: find.byType(PlaceGrid), matching: banner),
      findsNothing,
    );

    // full width inside the body's margins, 10 above the grid
    final card = tester.getRect(banner);
    final grid = tester.getRect(find.byType(PlaceGrid));
    expect(card.left, 16);
    expect(card.width, 1000 - 2 * 16);
    expect(grid.top - card.bottom, 10);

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
    final session = await pumpExplore(tester, observer: pushed);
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
    final session = await pumpExplore(tester);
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
    final session = await pumpExplore(tester);
    final bar = find.descendant(
      of: find.byKey(const ValueKey(EntityId.GRAINERY_ENTRANCE)),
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
    final session = await pumpExplore(tester);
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
    final session = await pumpExplore(tester);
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
      expect(r.height, StationCard.height);
    }
    expect(rects[0].left, 16);
    expect(rects[1].left, closeTo(16 + width + StationGrid.gap, 0.01));
    expect(rects[1].top, rects[0].top);
    expect(rects[2].top, rects[0].bottom + StationGrid.gap);

    // sprite on the left, the name beside it
    final anvil = find.byKey(const ValueKey(EntityId.ANVIL));
    final name = tester.getRect(
      find.descendant(of: anvil, matching: find.text('Anvil')),
    );
    expect(name.left, greaterThan(rects[1].left + StationCard.spriteSize));

    session.dispose();
  });

  testWidgets('each card names itself and what it is for', (tester) async {
    final semantics = tester.ensureSemantics();
    final session = await pumpExplore(tester);

    final pond = EntityId.TRANQUIL_POND.definition as FishingEntityDefinition;
    expect(
      find.bySemanticsLabel('Pond, level ${pond.requiredLevel}'),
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

  testWidgets('without its tool, a tree or the pond wears a lock', (
    tester,
  ) async {
    final session = await pumpExplore(tester, tools: false);

    Finder within(EntityId id, Finder f) =>
        find.descendant(of: find.byKey(ValueKey(id)), matching: f);

    // the tree keeps its level beside a lock, at full strength: a missing
    // tool doesn't dim the tile
    final tree = EntityId.TREE.definition as EncounterEntityDefinition;
    expect(within(EntityId.TREE, find.text('Lv ${tree.defence}')), findsOne);
    expect(within(EntityId.TREE, find.byIcon(Icons.lock_outline)), findsOne);
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey(EntityId.TREE)),
        matching: find.byType(Opacity),
      ),
      findsNothing,
    );
    expect(within(EntityId.TREE, find.byType(Opacity)), findsNothing);
    expect(within(EntityId.TRANQUIL_POND, find.byType(Opacity)), findsNothing);

    // the pond, its level met, is a lock alone
    expect(
      within(EntityId.TRANQUIL_POND, find.byIcon(Icons.lock_outline)),
      findsOneWidget,
    );

    // a fight asks for nothing
    expect(
      within(EntityId.CHICKEN, find.byIcon(Icons.lock_outline)),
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
        of: find.byKey(const ValueKey(EntityId.TREE)),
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
          of: find.byKey(ValueKey('find-flash-${id.name}')),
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
      of: find.byKey(const ValueKey(EntityId.CHICKEN)),
      matching: find.byType(CountPill),
    );

    expect(tester.widget<CountPill>(pillFinder).count, chicken.count);
    expect(tester.getSize(pillFinder).height, 20);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey(EntityId.CHICKEN)),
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
          of: find.byKey(const ValueKey(EntityId.CHICKEN)),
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
        of: find.byKey(const ValueKey(EntityId.TREE)),
        matching: find.text('Lv ${tree.defence}'),
      ),
    );
    expect(level.style!.fontSize, 15);
    expect(level.style!.fontSize, greaterThan(node.style!.fontSize!));

    session.dispose();
  });

  testWidgets('the tile being worked is marked active, and only while it '
      'runs', (tester) async {
    final session = await pumpExplore(tester);

    Finder barOn(EntityId id) => find.descendant(
      of: find.byKey(ValueKey(id)),
      matching: find.byKey(const ValueKey('place-tile-progress')),
    );
    expect(find.byKey(const ValueKey('place-tile-progress')), findsNothing);

    // start chopping the zone's own tree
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

    // a small bar along its foot fills with the action in hand, on that
    // tile alone, with no badge over the sprite
    final progress = barOn(EntityId.TREE);
    expect(progress, findsOneWidget);
    expect(barOn(EntityId.CHICKEN), findsNothing);
    expect(find.byKey(const ValueKey('place-tile-progress')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey(EntityId.TREE)),
        matching: find.byIcon(Icons.fast_forward),
      ),
      findsNothing,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester
          .widget<FillBar>(
            find.descendant(of: progress, matching: find.byType(FillBar)),
          )
          .value,
      closeTo(session.actionTimingController.actionProgress, 1e-9),
    );
    expect(
      tester
          .widget<FillBar>(
            find.descendant(of: progress, matching: find.byType(FillBar)),
          )
          .value,
      greaterThan(0),
    );

    // a paused loop is working nothing
    session.actionTimingController.stop();
    await settle(tester);
    expect(find.byKey(const ValueKey('place-tile-progress')), findsNothing);

    session.dispose();
  });

  testWidgets('an unfound dungeon waits off the tab, then stands as a banner', (
    tester,
  ) async {
    final session = await pumpExplore(tester, zoneId: ZoneId.SOUTHWOOD_FOREST);

    expect(find.byKey(const ValueKey(EntityId.GOBLIN_CAMP)), findsNothing);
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
    final camp = find.byKey(const ValueKey(EntityId.GOBLIN_CAMP));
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
      final anvil = tester.getRect(find.byKey(const ValueKey(EntityId.ANVIL)));
      final post = tester.getRect(
        find.byKey(const ValueKey(EntityId.TRADING_POST)),
      );
      expect(tester.getRect(stations).bottom, lessThan(anvil.top));
      expect(anvil.bottom, lessThan(tester.getRect(shops).top));
      expect(tester.getRect(shops).bottom, lessThan(post.top));
      expect(
        tester.widget(find.byKey(const ValueKey(EntityId.TRADING_POST))),
        isA<StationCard>(),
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
}

/// The names of the routes pushed, in order.
class _RouteLog extends NavigatorObserver {
  final names = <String?>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      names.add(route.settings.name);
}
