import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/drop_tables.dart';
import 'package:rpg/catalogs/dungeons/dungeon_id.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/hidden_cache_loot.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/item_drop_type.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/systems/exploration_system.dart';

// Hidden caches: exploring's treasure chest. A zone holds one tier, the one
// its Exploration level falls in; finds stack on one tile; tapping it opens
// them all like a dungeon chest into the zone's own crafting resources and,
// rarely, a piece of the Explorer's set of the cache's tier.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final factory = GameSessionFactory();

  GameSession buildSession() {
    final catalogs = factory.catalog1();
    return factory.create(
      save: factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  const noCache = {ZoneId.NULL, ZoneId.DEV_FOREST, ZoneId.DEV_DUNGEON_TESTING};
  final cachedZones = [
    for (final z in ZoneId.values)
      if (!noCache.contains(z) && z.definition.type != MapNodeType.TOWN) z,
  ];

  final caches = [
    for (final id in EntityId.values)
      if (id.definition is HiddenCacheEntityDefinition) id,
  ];
  SkillingGearTier tierOf(EntityId id) =>
      (id.definition as HiddenCacheEntityDefinition).tier;

  Set<ItemId> explorersSet() => {
    for (final id in ItemId.values)
      if (id.definition case SkillingGearDefinition(skill: SkillId.EXPLORATION))
        id,
  };

  test('one cache per tier of the Explorer\'s set', () {
    expect(caches.map(tierOf).toList(), SkillingGearTier.values);
    for (final tier in SkillingGearTier.values) {
      final table = explorersGearDropTable(tier);
      expect(table, hasLength(6), reason: tier.name);
      for (final line in table) {
        final def = line.id.definition as SkillingGearDefinition;
        expect(def.tier, tier);
      }
    }
  });

  test('every wild zone holds one cache, of the tier its level falls in', () {
    expect(cachedZones, hasLength(24));
    for (final zone in cachedZones) {
      final def = zone.definition;
      final entries = [
        for (final e in def.discoverableEntities)
          if (caches.contains(e.id)) e,
      ];
      expect(entries, hasLength(1), reason: zone.name);
      final entry = entries.single;
      expect(
        tierOf(entry.id),
        HiddenCacheEntityDefinition.tierForZoneLevel(def.explorationLevel),
        reason: zone.name,
      );
      // the meadow's waits a level, until the tutorial's first nodes are
      // behind the player
      expect(
        entry.unlockLevel,
        zone == ZoneId.TUTORIAL_FARM ? 2 : def.explorationLevel,
        reason: zone.name,
      );
      expect(hiddenCacheOf(zone), entry.id);
    }
    for (final zone in ZoneId.values.where((z) => !cachedZones.contains(z))) {
      expect(hiddenCacheOf(zone), isNull, reason: zone.name);
    }
  });

  test('a cache is lined with the zone\'s own crafting resources only', () {
    final gems = {for (final g in gemDropTable) g.id};
    for (final zone in cachedZones) {
      final lining = zoneResourceDropTable(zone);
      expect(lining, isNotEmpty, reason: zone.name);
      for (final line in lining) {
        final def = line.id.definition;
        expect(def, isNot(isA<EquipmentItemDefinition>()), reason: '$line');
        expect(def, isNot(isA<FoodItemDefinition>()), reason: '$line');
        expect(def, isNot(isA<BuffItemDefinition>()), reason: '$line');
        expect(gems.contains(line.id), isFalse, reason: line.id.name);
        expect(openableRolls.containsKey(line.id), isFalse);
        expect(line.id, isNot(ItemId.COINS));
      }

      // and every line is something the zone itself drops
      final dropped = <ItemId>{};
      for (final id in [
        ...zone.definition.discoverableEntities.map((e) => e.id),
        ...zone.definition.permanentEntities,
      ]) {
        final def = id.definition;
        if (def is! EncounterEntityDefinition) continue;
        dropped.addAll(def.itemDrops.flattened.map((e) => e.id));
        for (final roll in def.rolledBonusDrops) {
          dropped.addAll(roll.entries.flattened.map((e) => e.id));
        }
      }
      expect(
        lining.map((l) => l.id).toSet().difference(dropped),
        isEmpty,
        reason: zone.name,
      );
    }
  });

  test('gathered, monster and reagent materials all line a cache', () {
    final mine = zoneResourceDropTable(ZoneId.FOREST_MINE).map((l) => l.id);
    expect(mine, contains(ItemId.COPPER_ORE));
    final forest = zoneResourceDropTable(
      ZoneId.SOUTHWOOD_FOREST,
    ).map((l) => l.id).toSet();
    expect(forest.any((id) => id.definition is FireReagentDefinition), isTrue);
    expect(forest, contains(ItemId.OAK_LOGS));
  });

  test('caches are the only source of the Explorer\'s set', () {
    final set = explorersSet();
    expect(set, hasLength(30));
    final elsewhere = <ItemId>{};
    for (final id in EntityId.values) {
      final def = id.definition;
      if (def is! EncounterEntityDefinition) continue;
      elsewhere.addAll(def.itemDrops.flattened.map((e) => e.id));
      for (final roll in def.rolledBonusDrops) {
        elsewhere.addAll(roll.entries.flattened.map((e) => e.id));
      }
    }
    for (final rolls in openableRolls.values) {
      for (final r in rolls) {
        elsewhere.addAll(r.entries.flattened.map((e) => e.id));
      }
    }
    for (final d in DungeonId.values) {
      for (final r in d.definition.chestRolls) {
        elsewhere.addAll(r.entries.flattened.map((e) => e.id));
      }
    }
    expect(elsewhere.intersection(set), isEmpty);
  });

  test('finds stack on one tile; opening takes them all off it', () {
    final session = buildSession();
    final save = session.saveGameData;
    final zone = save.playerData.currentZoneId;
    save.playerData.currentZoneViewId = zone;
    final cache = hiddenCacheOf(zone)!;

    for (var i = 0; i < 300; i++) {
      session.explorationService.addEntityToCurrentZone(
        cache,
        1,
        save.playerData,
        save.worldData,
      );
    }
    final world = session.worldController;
    final tiles = world.viewedZoneEntities().where((e) => e.id == cache);
    expect(tiles, hasLength(1));
    expect(world.hiddenCachesWaiting(cache), 300);

    // nothing passes through the bag on the way
    expect(save.inventoryData.itemMap[cache], isNull);

    final loot = world.openHiddenCaches(cache);
    expect(world.hiddenCachesWaiting(cache), 0);
    expect(world.viewedZoneEntities().where((e) => e.id == cache), isEmpty);

    final def = cache.definition as HiddenCacheEntityDefinition;
    final lining = {for (final l in zoneResourceDropTable(zone)) l.id};
    final gear = {for (final l in explorersGearDropTable(def.tier)) l.id};
    // and the zone's own rarer scouting maps, where it has them
    final maps = {
      for (final r in cacheMapChances.keys)
        if (ScoutingMaps.mapOf(zone, r) case final m?) m,
    };
    expect(
      loot.map((l) => l.id).toSet().difference({...lining, ...gear, ...maps}),
      isEmpty,
    );
    // every cache rolls its lining in full
    final lined = loot
        .where((l) => lining.contains(l.id))
        .fold<int>(0, (sum, l) => sum + l.count);
    expect(lined, greaterThanOrEqualTo(300 * def.liningRolls));
    // and over three hundred, the long shot lands
    expect(loot.any((l) => gear.contains(l.id)), isTrue);
    expect(
      save.inventoryData.equipment.any((e) => gear.contains(e.id)),
      isTrue,
    );
    for (final l in loot.where((l) => lining.contains(l.id))) {
      expect(save.inventoryData.itemMap[l.id], greaterThanOrEqualTo(l.count));
    }

    // nothing left to open opens nothing
    expect(world.openHiddenCaches(cache), isEmpty);
    session.dispose();
  });

  test('opening one leaves the rest on the tile', () {
    final session = buildSession();
    final save = session.saveGameData;
    final zone = save.playerData.currentZoneId;
    save.playerData.currentZoneViewId = zone;
    final cache = hiddenCacheOf(zone)!;
    session.explorationService.addEntityToCurrentZone(
      cache,
      3,
      save.playerData,
      save.worldData,
    );
    session.worldController.openHiddenCaches(cache, max: 1);
    expect(session.worldController.hiddenCachesWaiting(cache), 2);
    session.dispose();
  });

  test('a stack of caches survives a save', () {
    final cache = HiddenCacheEntity(id: EntityId.SEALED_CACHE)..count = 7;
    final back = Entity.fromJson(cache.toJson());
    expect(back, isA<HiddenCacheEntity>());
    expect((back as HiddenCacheEntity).count, 7);
  });

  test('exploring turns caches up', () {
    final session = buildSession();
    final save = session.saveGameData;
    final zone = save.playerData.currentZoneId;
    final cache = hiddenCacheOf(zone)!;
    // a cache turns up off explore hits once its zone's level opens it
    // (design/EXPLORATION_NODES.md §11): explore at that level
    final unlock = zone.definition.discoverableEntities
        .firstWhere((e) => e.id == cache)
        .unlockLevel;
    final skill = save.playerData.skillData[SkillId.EXPLORATION]!;
    skill.xp = skill.xpTable[unlock < 1 ? 1 : unlock];
    final result = session.explorationSystem.explore(
      playerState: save.playerData,
      worldState: save.worldData,
      playerInventory: save.inventoryData,
      numTimesToExplore: 5000,
      offline: true,
    );
    expect(result.entities.any((e) => e.id == cache), isTrue);
    expect(
      session.explorationService.getEntity(cache, zone, save.worldData),
      isA<HiddenCacheEntity>(),
    );
    expect(ExplorationSystem.itemFindsEnabled, isFalse);
    session.dispose();
  });
}
