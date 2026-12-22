import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/dungeons/dungeon_id.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/data/encounter_data.dart';
import 'package:rpg/data/offline_progress_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/widgets/offline_progress_dialog.dart';

import 'support/explore_nodes.dart';

// design/EXPLORATION_NODES.md §6, "Dungeon key": one monster per zone drops
// a one-time key that opens the zone's dungeon. Flat chance, no pity, and
// exploring opens nothing.

/// Lands every swing at its top roll, and every chance roll comes up.
class _Lucky implements Random {
  @override
  double nextDouble() => 0;
  @override
  int nextInt(int max) => max - 1;
  @override
  bool nextBool() => true;
}

/// Every chance roll misses, so no key can drop.
class _Unlucky implements Random {
  @override
  double nextDouble() => 0.999999;
  @override
  int nextInt(int max) => max - 1;
  @override
  bool nextBool() => false;
}

void main() {
  final nodes = NodeService();

  GameSession buildSession([SaveGameData? save]) {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    return factory.create(
      save: save ?? factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  /// The zone's combat monsters, each with its kill rate per hour once the
  /// zone is fully explored.
  Map<EntityId, double> rosterOf(ZoneId zone) {
    final perHour = <EntityId, double>{};
    for (final n in NodeService.explorable(zone)) {
      for (final e in NodeService.entriesOf(n)) {
        final d = e.entity.definition;
        if (d is CombatEntityDefinition && !d.isDungeonBoss) {
          perHour[e.entity] =
              (perHour[e.entity] ?? 0) +
              nodes.baseRateAt(n, e) * NodeService.discoveriesToFullRate * 60;
        }
      }
    }
    return perHour;
  }

  int levelOf(EntityId id) => (id.definition as CombatEntityDefinition).level;

  bool hasDungeon(ZoneId zone) => zone.definition.permanentEntities.any(
    (e) => e.definition is DungeonEntityDefinition,
  );

  /// Kills one of [entity] in [zoneId] with a single live swing at a pool
  /// standing on one hitpoint, and returns what the swing paid.
  ({List<ItemId> items, int kills}) killOne(
    GameSession session,
    ZoneId zoneId,
    EntityId entity,
    Random rng,
  ) {
    final world = session.saveGameData.worldData;
    final zone = world.zones[zoneId]!;
    exploreNodeOf(zone, world, entity, nodes: nodes);
    nodes.settle(zone, DateTime.now());
    final pool = nodes.poolFor(zone, entity)!;
    pool.count = 50;
    pool.hitpoints = 1;
    final encounter = EncounterData()
      ..entity = pool
      ..isActive = true;
    final result = session.encounterSystem.executePlayerAction(
      playerState: session.saveGameData.playerData,
      encounter: encounter,
      worldState: world,
      playerInventory: session.saveGameData.inventoryData,
      rng: rng,
    );
    return (
      items: [for (final s in result.items) s.id as ItemId],
      kills: result.entitiesDefeated.fold(0, (sum, s) => sum + s.count),
    );
  }

  group('the catalog', () {
    test('every zone dungeon has a key, and only those zones do', () {
      for (final zone in ZoneId.values) {
        final key = zone.definition.dungeonKey;
        final dev = zone == ZoneId.DEV_DUNGEON_TESTING;
        expect(
          key != null,
          hasDungeon(zone) && !dev,
          reason: '${zone.name} key ${key == null ? 'missing' : 'unexpected'}',
        );
      }
    });

    test('the holder is the zone\'s top-level monster, ties broken by the '
        'highest full-explore kill rate', () {
      for (final zone in ZoneId.values) {
        final key = zone.definition.dungeonKey;
        if (key == null) continue;
        final roster = rosterOf(zone);
        expect(roster, contains(key.holder), reason: zone.name);
        final top = roster.keys.map(levelOf).reduce(max);
        expect(levelOf(key.holder), top, reason: zone.name);
        for (final MapEntry(key: id, value: rate) in roster.entries) {
          if (levelOf(id) == top && id != key.holder) {
            expect(
              rate,
              lessThan(roster[key.holder]!),
              reason: '${zone.name}: ${id.name} out-respawns the holder',
            );
          }
        }
      }
    });

    test('each key is its own item and maps back to its zone', () {
      final items = <ItemId>{};
      for (final zone in ZoneId.values) {
        final key = zone.definition.dungeonKey;
        if (key == null) continue;
        expect(items.add(key.item), isTrue, reason: key.item.name);
        expect(ZoneId.ofDungeonKey(key.item), zone);
        expect(key.oneIn, greaterThan(1));
      }
      expect(ZoneId.ofDungeonKey(ItemId.GOBLIN_QUEEN_KEY), isNull);
    });
  });

  group('the drop', () {
    test('a dungeon is shut on a new game, and exploring never opens it', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      expect(world.dungeonOpen(ZoneId.TUTORIAL_FARM), isFalse);
      exploreZoneTo(zone, 100);
      expect(world.dungeonOpen(ZoneId.TUTORIAL_FARM), isFalse);
      // a zone with no key needs none
      expect(world.dungeonOpen(ZoneId.DEV_DUNGEON_TESTING), isTrue);
      session.dispose();
    });

    test('killing the holder can drop the key, which opens the dungeon '
        'and goes in the bag', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      final key = ZoneId.TUTORIAL_FARM.definition.dungeonKey!;

      final kill = killOne(session, ZoneId.TUTORIAL_FARM, key.holder, _Lucky());
      expect(kill.kills, greaterThan(0));
      expect(kill.items, contains(key.item));
      expect(world.dungeonOpen(ZoneId.TUTORIAL_FARM), isTrue);
      expect(
        session.inventoryService.getItemCount(
          session.saveGameData.inventoryData,
          key.item,
        ),
        1,
      );
      expect(session.worldController.viewedZoneLockedDungeons(), isEmpty);
      session.dispose();
    });

    test('it drops once: later kills roll nothing', () {
      final session = buildSession();
      final key = ZoneId.TUTORIAL_FARM.definition.dungeonKey!;
      killOne(session, ZoneId.TUTORIAL_FARM, key.holder, _Lucky());
      final again = killOne(
        session,
        ZoneId.TUTORIAL_FARM,
        key.holder,
        _Lucky(),
      );
      expect(again.kills, greaterThan(0));
      expect(again.items, isNot(contains(key.item)));
      expect(
        session.inventoryService.getItemCount(
          session.saveGameData.inventoryData,
          key.item,
        ),
        1,
      );
      session.dispose();
    });

    test('a missed roll opens nothing', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      final key = ZoneId.TUTORIAL_FARM.definition.dungeonKey!;
      // a kill on its last hitpoint lands whatever the roll
      final kill = killOne(
        session,
        ZoneId.TUTORIAL_FARM,
        key.holder,
        _Unlucky(),
      );
      if (kill.kills > 0) {
        expect(kill.items, isNot(contains(key.item)));
      }
      expect(world.dungeonOpen(ZoneId.TUTORIAL_FARM), isFalse);
      session.dispose();
    });

    test('other monsters in the zone never drop it', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      final kill = killOne(
        session,
        ZoneId.TUTORIAL_FARM,
        EntityId.FIELD_RAT,
        _Lucky(),
      );
      expect(kill.kills, greaterThan(0));
      expect(world.dungeonOpen(ZoneId.TUTORIAL_FARM), isFalse);
      session.dispose();
    });

    test('the key belongs to its zone: the holder killed elsewhere drops '
        'nothing', () {
      // the Ashen Vaults' holder also lives in Moltenspire Peaks
      final holder = ZoneId.ASHRIDGE_MOUNTAINS.definition.dungeonKey!.holder;
      expect(rosterOf(ZoneId.MOLTENSPIRE_PEAKS), contains(holder));
      expect(
        ZoneId.MOLTENSPIRE_PEAKS.definition.dungeonKey!.holder,
        isNot(holder),
      );

      final session = buildSession();
      final world = session.saveGameData.worldData;
      final kill = killOne(session, ZoneId.MOLTENSPIRE_PEAKS, holder, _Lucky());
      expect(kill.kills, greaterThan(0));
      expect(world.dungeonOpen(ZoneId.ASHRIDGE_MOUNTAINS), isFalse);
      expect(world.dungeonOpen(ZoneId.MOLTENSPIRE_PEAKS), isFalse);
      session.dispose();
    });
  });

  group('saves', () {
    Map<String, dynamic> raw(SaveGameData save) =>
        jsonDecode(jsonEncode(save.toJson())) as Map<String, dynamic>;

    test('found keys survive a save and load', () {
      final world = WorldData(zones: {}, dungeonKeys: {ZoneId.SWAMP});
      final loaded = WorldData.fromJson(
        jsonDecode(jsonEncode(world.toJson())) as Map<String, dynamic>,
      );
      expect(loaded.dungeonKeys, {ZoneId.SWAMP});
      expect(loaded.needsDungeonKeyMigration, isFalse);
    });

    test('a save from before keys keeps the dungeons it could enter', () {
      final factory = GameSessionFactory();
      final catalogs = factory.catalog1();
      final save = factory.newGame(catalogs);
      // the Grainery has a clear on record
      save.dungeonProgress.cleared[DungeonId.GRAINERY] = {0};
      // Southwood was explored to the old 75% gate
      exploreZoneTo(save.worldData.zones[ZoneId.SOUTHWOOD_FOREST]!, 75);
      // Reedwater was barely explored and never entered
      exploreZoneTo(save.worldData.zones[ZoneId.REEDWATER_VALE]!, 40);

      final json = raw(save);
      (json['worldData'] as Map<String, dynamic>).remove('dungeonKeys');
      final legacy = SaveGameData.fromJson(json);
      expect(legacy.worldData.needsDungeonKeyMigration, isTrue);

      final session = buildSession(legacy);
      final world = session.saveGameData.worldData;
      expect(world.needsDungeonKeyMigration, isFalse);
      expect(world.dungeonOpen(ZoneId.TUTORIAL_FARM), isTrue);
      expect(world.dungeonOpen(ZoneId.SOUTHWOOD_FOREST), isTrue);
      expect(world.dungeonOpen(ZoneId.REEDWATER_VALE), isFalse);
      session.dispose();
    });

    test('a save with the list never migrates', () {
      final factory = GameSessionFactory();
      final catalogs = factory.catalog1();
      final save = factory.newGame(catalogs);
      save.dungeonProgress.cleared[DungeonId.GRAINERY] = {0};
      final loaded = SaveGameData.fromJson(raw(save));
      final session = buildSession(loaded);
      expect(
        session.saveGameData.worldData.dungeonOpen(ZoneId.TUTORIAL_FARM),
        isFalse,
      );
      session.dispose();
    });
  });

  testWidgets('the offline summary leads with a dungeon its key opened', (
    tester,
  ) async {
    final session = buildSession();
    registerCatalogIconResolvers();
    final key = ZoneId.TUTORIAL_FARM.definition.dungeonKey!;
    final report = OfflineProgressReport()
      ..timeAway = const Duration(hours: 2)
      ..actionCount = 100;
    session.inventoryService.addItems(report.items, [
      ObjectStack<ItemId>(id: key.item, count: 1),
    ]);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<GameSession>.value(value: session),
          ChangeNotifierProvider<InventoryController>.value(
            value: session.inventoryController,
          ),
          ChangeNotifierProvider<BuffController>.value(
            value: session.buffController,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OfflineProgressBody(report: report),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final row = find.byKey(ValueKey('offline-dungeon-key-${key.item.name}'));
    // news: a highlight, above the loot that carried it
    expect(find.text('HIGHLIGHTS'), findsOneWidget);
    expect(row, findsOneWidget);
    expect(
      tester.getTopLeft(row).dy,
      lessThan(tester.getTopLeft(find.text('GAINED')).dy),
    );
    session.dispose();
  });
}
