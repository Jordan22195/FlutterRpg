import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/exploration_service.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = ExplorationService();

  GameSession buildSession() {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    return factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  void setExplorationLevel(GameSession session, int level) {
    final skill =
        session.saveGameData.playerData.skillData[SkillId.EXPLORATION]!;
    skill.xp = skill.xpTable[level];
  }

  double explorationXp(GameSession session) =>
      session.saveGameData.playerData.skillData[SkillId.EXPLORATION]!.xp;

  group('forage odds', () {
    test('an empty table gives nothing', () {
      final orphan = WeightedDropTableEntry<ItemId>(id: ItemId.LOGS, weight: 1);
      expect(service.findChance(orphan, []), 0);
    });
  });

  group('availableAt', () {
    test('admits an entry at exactly its unlock level', () {
      final table = [
        WeightedDropTableEntry<ItemId>(id: ItemId.LOGS, weight: 1),
        WeightedDropTableEntry<ItemId>(
          id: ItemId.RUBY,
          weight: 1,
          unlockLevel: 8,
        ),
      ];

      expect(WeightedDropTableService.availableAt(table, 7), hasLength(1));
      expect(WeightedDropTableService.availableAt(table, 8), hasLength(2));
      expect(WeightedDropTableService.availableAt(table, 99), hasLength(2));
      // an ungated table passes straight through
      expect(
        WeightedDropTableService.availableAt([table.first], 0),
        hasLength(1),
      );
    });
  });

  group('explore action', () {
    test('a town with nothing to find yields nothing and does not throw', () {
      final session = buildSession();
      final save = session.saveGameData;
      save.playerData.currentZoneId = ZoneId.SOUTH_HAVEN;

      final result = session.explorationSystem.explore(
        playerState: save.playerData,
        worldState: save.worldData,
        playerInventory: save.inventoryData,
      );

      expect(result.entities, isEmpty);
      expect(result.xp, 0);
      expect(explorationXp(session), 0);
      expect(
        save.worldData.zones[ZoneId.SOUTH_HAVEN]!.discoveredEntities,
        isEmpty,
      );
      session.dispose();
    });

    test('timing test of single explores', () {
      final session = buildSession();
      final save = session.saveGameData;

      expect(explorationXp(session), 0);
      final start = DateTime.now();
      for (int i = 0; i < 500000; i++) {
        session.worldController.doExplore(1);
      }
      final end = DateTime.now();
      print(start.difference(end));

      // the meadow's baseline table is uniform, so every find pays the
      // zone's whole pool
      session.dispose();
    });

    test('exploring awards exploration xp', () {
      final session = buildSession();
      final save = session.saveGameData;

      expect(explorationXp(session), 0);

      session.worldController.doExplore(1);

      // the meadow's baseline table is uniform, so every find pays the
      // zone's whole pool — read that pool off the catalog rather than
      // restating it, since it is a tuning number
      final pool = save.playerData.currentZoneId.definition.xpPerExplore;
      expect(explorationXp(session), closeTo(pool.toDouble(), 1e-9));
      session.dispose();
    });

    test('a locked discovery is no explore target until its level', () {
      // whichever entry the meadow gates, read off the catalog: which
      // monster is gated and at what level are tuning decisions that have
      // moved before, but the gate itself is the mechanic under test
      final gated = ZoneId.TUTORIAL_FARM.definition.discoverableEntities
          .where((e) => e.unlockLevel > 1)
          .reduce((a, b) => a.unlockLevel <= b.unlockLevel ? a : b);

      final session = buildSession();
      final save = session.saveGameData;

      // a node is only a target once its entity opens: weakest-first and
      // the ones beyond you, between them, are every target there is
      Iterable<EntityId?> tableAt(int level) {
        setExplorationLevel(session, level);
        final queue = session.explorationSystem.targetOrder(
          save.playerData,
          save.worldData,
          ZoneId.TUTORIAL_FARM,
        );
        return [...queue.order, ...queue.stalled].map((t) => t.entity);
      }

      expect(tableAt(gated.unlockLevel - 1), isNot(contains(gated.id)));
      expect(tableAt(gated.unlockLevel), contains(gated.id));

      session.dispose();
    });
  });

  group('zone details', () {
    test('lists locked and unlocked discoveries with live odds', () {
      final session = buildSession();
      final save = session.saveGameData;
      setExplorationLevel(session, 1);

      final details = session.explorationSystem.buildZoneDetails(
        save.playerData,
        ZoneId.TUTORIAL_FARM,
      );

      expect(details.zoneLevel, 1);
      expect(details.explorationLevel, 1);
      expect(
        details.xpPerExplore,
        ZoneId.TUTORIAL_FARM.definition.xpPerExplore,
      );

      // the catalog decides which nodes the meadow holds and which of them
      // it gates; the split below is read against that rather than against
      // a roster this test would have to be edited to keep up with
      final table = ZoneId.TUTORIAL_FARM.definition.discoverableEntities;
      final gatedEntries = table.where((e) => e.unlockLevel > 1).toList();
      final baseEntries = table.where((e) => e.unlockLevel <= 1).toList();
      expect(gatedEntries, isNotEmpty, reason: 'the meadow gates nothing');

      for (final entry in gatedEntries) {
        final row = details.entities.firstWhere(
          (d) => d.name == entry.id.definition.name,
        );
        expect(row.locked, isTrue);
        expect(row.unlockLevel, entry.unlockLevel);
        expect(row.chance, 0);
      }

      // the baseline entities are open: each row is its share of the
      // meadow's nodes, and finding its first node pays a lump of xp
      final unlocked = details.entities.where((d) => !d.locked).toList();
      expect(unlocked, hasLength(baseEntries.length));
      final nodeCount = NodeId.inZone(ZoneId.TUTORIAL_FARM).length;
      for (final d in unlocked) {
        if ((d.id as EntityId).definition is HiddenCacheEntityDefinition) {
          continue;
        }
        expect(d.minCount, greaterThan(0), reason: d.name);
        expect(d.chance, closeTo(d.minCount / nodeCount, 1e-9));
        expect(d.xp, greaterThan(0));
      }

      expect(details.lockedCount, greaterThan(0));
      session.dispose();
    });

    test('outlevelling a zone unlocks its rares', () {
      final session = buildSession();
      final save = session.saveGameData;
      setExplorationLevel(session, 21);

      final details = session.explorationSystem.buildZoneDetails(
        save.playerData,
        ZoneId.TUTORIAL_FARM,
      );

      expect(details.levelsAboveZone, 20);
      expect(details.lockedCount, 0);
      expect(details.entities.every((d) => !d.locked), isTrue);
      session.dispose();
    });
  });
}
