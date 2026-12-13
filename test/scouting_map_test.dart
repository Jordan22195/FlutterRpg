import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/hidden_cache_loot.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/data/blacksmithing_recipes.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/widgets/chest_loot_dialog.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'support/explore_nodes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  GameSession buildSession() {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    return factory.create(
      save: factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  int discovered(GameSession session, ZoneId zone) =>
      session.saveGameData.worldData.zones[zone]!.discoveredEntities.fold<int>(
        0,
        (sum, e) => switch (e) {
          // a map can turn up a hidden cache too, one per find
          EncounterEntity() => sum + e.count,
          HiddenCacheEntity() => sum + e.count,
          _ => sum,
        },
      );

  test('a mining node unlocks at the level its ore is smelted at', () {
    // the level is the vein's own, and no zone entry repeats it
    for (final e in {
      EntityId.COPPER: ItemId.COPPER_ORE,
      EntityId.IRON: ItemId.IRON_ORE,
      EntityId.COAL_VEIN: ItemId.COAL,
      EntityId.GOLD_VEIN: ItemId.GOLD_ORE,
      EntityId.MITHRIL_VEIN: ItemId.MITHRIL_ORE,
      EntityId.ADAMANTITE_VEIN: ItemId.ADAMANTITE_ORE,
      EntityId.RUNITE_VEIN: ItemId.RUNEITE_ORE,
      EntityId.DRAGONITE_VEIN: ItemId.DRAGON_ORE,
    }.entries) {
      final def = e.key.definition as EncounterEntityDefinition;
      final smelt = blacksmithingRecipes
          .where((r) => r.inputs.containsKey(e.value) && r.name.contains('Bar'))
          .map((r) => r.levelRequirement)
          .reduce((a, b) => a < b ? a : b);
      expect(def.discoveryLevel, smelt, reason: e.key.name);
    }

    int smeltLevel(ItemId ore) => blacksmithingRecipes
        .where((r) => r.inputs.containsKey(ore) && r.name.contains('Bar'))
        .map((r) => r.levelRequirement)
        .reduce((a, b) => a < b ? a : b);

    const veins = {
      EntityId.COPPER: ItemId.COPPER_ORE,
      EntityId.IRON: ItemId.IRON_ORE,
      EntityId.COAL_VEIN: ItemId.COAL,
      EntityId.GOLD_VEIN: ItemId.GOLD_ORE,
      EntityId.MITHRIL_VEIN: ItemId.MITHRIL_ORE,
      EntityId.ADAMANTITE_VEIN: ItemId.ADAMANTITE_ORE,
    };
    for (final zone in ZoneId.values) {
      if (zone.name.startsWith('DEV')) continue;
      for (final entry in zone.definition.discoverableEntities) {
        final ore = veins[entry.id];
        if (ore == null) continue;
        expect(
          entry.unlockLevel,
          smeltLevel(ore),
          reason: '${entry.id.name} in ${zone.name}',
        );
      }
    }
  });

  test('equipment names carry no rarity, and a weapon has a dps', () {
    final dagger = ItemId.COPPER_DAGGER.build() as WeaponItem;
    dagger.quality = Rarity.RARE;
    expect(dagger.displayName, 'Copper Dagger');
    expect(
      dagger.damagePerSecond,
      closeTo(
        dagger.damage / (dagger.actionInterval.inMicroseconds / 1e6),
        1e-9,
      ),
    );
    expect(dagger.damagePerSecond, greaterThan(0));
  });

  /// Discovers everything on [node] in its zone once.
  void findNode(GameSession session, NodeId node) {
    final world = session.saveGameData.worldData;
    final zone = world.zones[node.definition.zone]!;
    final nodes = session.explorationSystem.nodeService;
    // at its full rate: a map grows farms by a span of their rates, and a
    // single discovery's share of a rate is too small to show in one
    exploreNodeFully(
      zone,
      world,
      node,
      nodes: nodes,
      times: NodeService.discoveriesToFullRate.round(),
    );
  }

  test('scouting a zone grows its farms by a span of their rates', () {
    // a map adds entities again: every farm a found node feeds grows by the
    // map's span of the zone's rate, at once and past the cap
    final session = buildSession();
    final world = session.saveGameData.worldData;
    final system = session.explorationSystem;
    expect(
      system.scoutZone(
        zoneId: ZoneId.TUTORIAL_FARM,
        worldState: world,
        span: const Duration(minutes: 5),
      ),
      isNull,
      reason: 'nothing found there yet',
    );
    findNode(session, NodeId.SOUTHGLEN_ROOT_CELLAR);
    final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
    final nodes = system.nodeService;
    final before = {
      for (final e in [EntityId.FIELD_RAT, EntityId.COPPER])
        e: nodes.poolFor(zone, e)!.count,
    };
    final result = system.scoutZone(
      zoneId: ZoneId.TUTORIAL_FARM,
      worldState: world,
      span: const Duration(hours: 1),
    )!;
    for (final e in [EntityId.FIELD_RAT, EntityId.COPPER]) {
      final grown = (nodes.typeRegenPerMinute(zone, e) * 60).floor();
      expect(
        result.entities.singleWhere((s) => s.id == e).count,
        grown,
        reason: e.name,
      );
      expect(nodes.poolFor(zone, e)!.count, before[e]! + grown);
    }
    session.dispose();
  });

  const maps = {
    ItemId.SCOUTING_MAP_SOUTHWOOD_FOREST: ZoneId.SOUTHWOOD_FOREST,
    ItemId.SCOUTING_MAP_DARKWOOD_FOREST: ZoneId.DARKWOOD_FOREST,
    ItemId.SCOUTING_MAP_FOREST_MINE: ZoneId.FOREST_MINE,
  };

  test('a map is worth a duration of growth set by its rarity', () {
    const expected = {
      Rarity.COMMON: Duration(hours: 1),
      Rarity.UNCOMMON: Duration(minutes: 30),
      Rarity.RARE: Duration(hours: 1),
      Rarity.EPIC: Duration(hours: 4),
      Rarity.LEGENDARY: Duration(hours: 12),
    };
    for (final e in expected.entries) {
      expect(ScoutingMapItemDefinition.durationFor(e.key), e.value);
    }
    // every map's description quotes its own duration
    for (final id in ItemId.values) {
      final def = id.definition;
      if (def is! ScoutingMapItemDefinition) continue;
      expect(
        def.description,
        contains(ScoutingMapItemDefinition.useTextFor(def.quality)),
        reason: id.name,
      );
    }
  });

  test('every mapped zone has a map at each rarity, and only one', () {
    const mapped = [
      ZoneId.TUTORIAL_FARM,
      ZoneId.SOUTHWOOD_FOREST,
      ZoneId.DARKWOOD_FOREST,
      ZoneId.FOREST_MINE,
      ZoneId.SWAMP,
      ZoneId.MAPLEWATER_LAKE,
    ];
    var seen = 0;
    for (final zone in mapped) {
      for (final r in Rarity.values) {
        if (r == Rarity.JUNK) continue;
        final id = ScoutingMaps.mapOf(zone, r);
        expect(id, isNotNull, reason: '${zone.name} ${r.name}');
        expect(id!.definition.quality, r);
        expect(ScoutingMaps.zoneFor(id), zone);
        seen++;
      }
    }
    final all = ItemId.values.where(ScoutingMaps.isMap).toList();
    expect(all, hasLength(seen));
  });

  test('a mapped zone\'s hidden cache holds its rarer maps, not common', () {
    const zone = ZoneId.SOUTHWOOD_FOREST;
    final cache = hiddenCacheOf(zone)!;
    final rolls = hiddenCacheRolls(cache, zone);
    final maps = {
      for (final roll in rolls)
        for (final e in roll.entries)
          if (ScoutingMaps.isMap(e.id)) e.id: roll.chance,
    };
    expect(maps, {
      for (final e in cacheMapChances.entries)
        ScoutingMaps.mapOf(zone, e.key)!: e.value,
    });
    // each mapped zone's cache, and the map is that zone's own
    for (final z in ZoneId.values) {
      final c = hiddenCacheOf(z);
      if (c == null) continue;
      for (final roll in hiddenCacheRolls(c, z)) {
        for (final e in roll.entries) {
          if (!ScoutingMaps.isMap(e.id)) continue;
          expect(ScoutingMaps.zoneFor(e.id), z, reason: z.name);
          expect(e.id.definition.quality, isNot(Rarity.COMMON));
        }
      }
    }
  });

  test('the preview quotes what using the map reveals', () {
    final session = buildSession();
    final skill =
        session.saveGameData.playerData.skillData[SkillId.EXPLORATION]!;
    skill.xp = skill.xpTable[60];
    final inventory = session.inventoryController;
    const id = ItemId.SCOUTING_MAP_FOREST_MINE_UNCOMMON;
    expect(inventory.scoutingPreview(id)!.finds, 0);
    findNode(
      session,
      NodeId.values.firstWhere((n) {
        return n.definition.zone == ZoneId.FOREST_MINE &&
            !NodeService.isDungeon(n);
      }),
    );
    final preview = inventory.scoutingPreview(id)!;
    expect(preview.duration, const Duration(minutes: 30));
    expect(preview.finds, greaterThan(0));
    inventory.devSetItemCount(id, 1);
    final result = inventory.useItem(id)!;
    expect(result.entities.fold<int>(0, (s, e) => s + e.count), preview.finds);
    expect(inventory.scoutingPreview(ItemId.COPPER_ORE), isNull);
    session.dispose();
  });

  test('each map is matched to its zone', () {
    for (final entry in maps.entries) {
      expect(ScoutingMaps.zoneFor(entry.key), entry.value);
    }
  });

  test('using a map spends it and adds entities to its zone', () {
    final session = buildSession();
    final inventory = session.inventoryController;
    inventory.devSetItemCount(ItemId.SCOUTING_MAP_FOREST_MINE, 2);
    // nothing found there yet: the map is kept
    expect(inventory.useItem(ItemId.SCOUTING_MAP_FOREST_MINE), isNull);
    expect(inventory.getItemCount(ItemId.SCOUTING_MAP_FOREST_MINE), 2);

    findNode(
      session,
      NodeId.values.firstWhere((n) {
        return n.definition.zone == ZoneId.FOREST_MINE &&
            !NodeService.isDungeon(n);
      }),
    );
    final result = inventory.useItem(ItemId.SCOUTING_MAP_FOREST_MINE);
    expect(result, isNotNull);
    expect(result!.zone, ZoneId.FOREST_MINE);
    expect(inventory.getItemCount(ItemId.SCOUTING_MAP_FOREST_MINE), 1);
    expect(discovered(session, ZoneId.FOREST_MINE), greaterThan(0));
    session.dispose();
  });

  test('the trading post always shelves every map', () {
    final def = EntityId.TRADING_POST.definition as ShopEntityDefinition;
    for (final id in maps.keys) {
      final entry = def.shopStockPool.singleWhere((e) => e.itemId == id);
      expect(entry.alwaysStocked, isTrue, reason: id.name);
    }
  });

  testWidgets('the info dialog of a held map offers Use, then shows the haul', (
    tester,
  ) async {
    final session = buildSession();
    final skill =
        session.saveGameData.playerData.skillData[SkillId.EXPLORATION]!;
    skill.xp = skill.xpTable[60];
    findNode(
      session,
      NodeId.values.firstWhere((n) {
        return n.definition.zone == ZoneId.FOREST_MINE &&
            !NodeService.isDungeon(n);
      }),
    );
    session.inventoryController.devSetItemCount(
      ItemId.SCOUTING_MAP_FOREST_MINE,
      1,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<InventoryController>.value(
        value: session.inventoryController,
        child: ChangeNotifierProvider.value(
          value: session.buffController,
          child: MaterialApp(
            home: Scaffold(
              body: ItemStackTile<ItemId>(
                size: 48,
                id: ItemId.SCOUTING_MAP_FOREST_MINE,
                count: 1,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(ItemStackTile<ItemId>));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('item-use-button')), findsOneWidget);
    expect(find.textContaining('Grows 1 hour of the zone'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('item-use-button')));
    // the finds are revealed the way a chest's haul is: the chest dialog's
    // opening plays first, then the tiles pop in
    await tester.pump();
    await tester.pump();
    expect(find.byType(ChestLootDialog), findsOneWidget);
    expect(find.byKey(const ValueKey('scouting-total')), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('scouting-total')), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key as ValueKey<String>).value.startsWith('scouted-'),
      ),
      findsWidgets,
    );
    session.dispose();
  });

  test('skilling gear tiers are rarities that scale like any gear', () {
    const expected = {
      SkillingGearTier.BASIC: Rarity.COMMON,
      SkillingGearTier.NOVICE: Rarity.UNCOMMON,
      SkillingGearTier.APPRENTICE: Rarity.RARE,
      SkillingGearTier.ADVANCED: Rarity.EPIC,
      SkillingGearTier.MASTER: Rarity.LEGENDARY,
    };
    var seen = 0;
    for (final id in ItemId.values) {
      final def = id.definition;
      if (def is! SkillingGearDefinition) continue;
      seen++;
      final piece = id.build() as EquipmentItem;
      expect(piece.quality, expected[def.tier], reason: id.name);
      // even rolled at a different rarity, the piece keeps its tier's
      piece.quality = Rarity.COMMON;
      expect(piece.quality, expected[def.tier], reason: id.name);
      // and the tier's rarity pays out as any gear's does: the skill stat
      // at its multiplier, and its secondary rolls on top
      expect(
        piece.effectiveSkillBonus[def.skill],
        def.budgetAt(def.tier.rarity),
        reason: id.name,
      );
      expect(piece.needsSecondaryRolls, def.tier.rarity.secondaryRolls > 0);
      piece.rollSecondaries();
      expect(
        piece.secondaryRolls,
        hasLength(def.tier.rarity.secondaryRolls),
        reason: id.name,
      );
    }
    expect(seen, greaterThan(0));
  });
}
