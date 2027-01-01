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

      // an action pays the selected node's xp once if it lands, nothing if
      // it misses: explore until one lands
      final node = session.explorationSystem.selectedNode(
        save.worldData,
        save.playerData.currentZoneId,
      )!;
      final xp = session.explorationSystem.nodeService.xpOf(node);
      for (var i = 0; i < 50 && explorationXp(session) == 0; i++) {
        session.worldController.doExplore(1);
        expect(explorationXp(session), anyOf(0, closeTo(xp, 1e-9)));
      }
      expect(explorationXp(session), closeTo(xp, 1e-9));
      session.dispose();
    });

    test('every node in a zone can be explored at level 1', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      setExplorationLevel(session, 1);
      for (final node in NodeId.inZone(ZoneId.TUTORIAL_FARM)) {
        world.zones[ZoneId.TUTORIAL_FARM]!.pickedTarget = 'node:${node.name}';
        expect(
          session.explorationSystem.selectedNode(world, ZoneId.TUTORIAL_FARM),
          node,
        );
      }
      session.dispose();
    });
  });

  group('zone details', () {
    test('lists every entity unlocked, whatever the level', () {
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
      expect(
        details.entities,
        hasLength(ZoneId.TUTORIAL_FARM.definition.discoverableEntities.length),
      );
      expect(details.entities.every((d) => !d.locked), isTrue);

      // each row is its share of the meadow's nodes
      final nodeCount = NodeId.inZone(ZoneId.TUTORIAL_FARM).length;
      for (final d in details.entities) {
        if ((d.id as EntityId).definition is HiddenCacheEntityDefinition) {
          continue;
        }
        expect(d.minCount, greaterThan(0), reason: d.name);
        expect(d.chance, closeTo(d.minCount / nodeCount, 1e-9));
        expect(d.xp, greaterThan(0));
      }
      session.dispose();
    });

    test('levels above the zone are counted', () {
      final session = buildSession();
      final save = session.saveGameData;
      setExplorationLevel(session, 21);

      final details = session.explorationSystem.buildZoneDetails(
        save.playerData,
        ZoneId.TUTORIAL_FARM,
      );

      expect(details.levelsAboveZone, 20);
      session.dispose();
    });
  });
}
