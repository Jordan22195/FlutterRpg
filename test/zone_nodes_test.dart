import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/explore_target.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/node_service.dart';

/// design/ZONE_NODES.md: how a zone's nodes are authored (bands, unlocks,
/// roads), Survey Stakes, survey loot off base rates, and the mapping
/// budget's xp and time.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final nodes = NodeService();
  final t0 = DateTime(2026, 11, 29, 12);

  /// The zones authored to ZONE_NODES.md: the ones with a mapping budget.
  final authored = [
    for (final z in ZoneId.values)
      if (z.definition.mapMinutes > 0) z,
  ];

  WorldData freshWorld() {
    final factory = GameSessionFactory();
    return factory.newGame(factory.catalog1()).worldData;
  }

  GameSession buildSession([WorldData? world]) {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final save = factory.newGame(catalogs);
    return factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
  }

  void find(Zone zone, WorldData world, NodeId node) {
    final target = nodes
        .targets(zone, world, 999)
        .firstWhere((t) => t.node == node);
    expect(nodes.applyDamage(zone, world, target, target.maxHp, t0), isNotNull);
  }

  test('the authored zones are Southglen and Southwood', () {
    expect(authored, [ZoneId.TUTORIAL_FARM, ZoneId.SOUTHWOOD_FOREST]);
  });

  group('catalog rules (§2, §6.5)', () {
    for (final zone in authored) {
      final areas = [
        for (final n in NodeId.inZone(zone))
          if (!n.definition.isRoad) n,
      ];
      final roads = [
        for (final n in NodeId.inZone(zone))
          if (n.definition.isRoad) n,
      ];

      test('${zone.name} has 6–12 nodes, not counting roads', () {
        expect(areas.length, inInclusiveRange(6, 12));
      });

      test('${zone.name}: every node but a road feeds 2–5 entities', () {
        for (final n in areas) {
          final count =
              n.definition.rates.length +
              n.definition.unlocks
                  .where((e) => e.definition is DungeonEntityDefinition)
                  .length;
          expect(count, inInclusiveRange(2, 5), reason: n.name);
          expect(n.definition.rates.every((r) => r.band != null), isTrue);
        }
        for (final n in roads) {
          expect(n.definition.rates, isEmpty, reason: n.name);
          expect(n.definition.unlocks, isEmpty, reason: n.name);
        }
      });

      test('${zone.name}: its first node opens at its own level', () {
        final lowest = areas.map((n) => n.definition.unlockLevel).reduce(min);
        expect(lowest, zone.definition.explorationLevel);
      });

      test('${zone.name}: no node opens before what it feeds', () {
        final gates = {
          for (final e in zone.definition.discoverableEntities)
            e.id: e.unlockLevel,
        };
        for (final n in areas) {
          for (final e in n.definition.entities) {
            expect(
              n.definition.unlockLevel,
              greaterThanOrEqualTo(gates[e] ?? 0),
              reason: '${n.name} feeds ${e.name}',
            );
          }
        }
      });

      test('${zone.name}: only fires and shops stand from the start', () {
        for (final e in zone.definition.permanentEntities) {
          final def = e.definition;
          expect(
            def is FirePitEntityDefinition || def is ShopEntityDefinition,
            isTrue,
            reason: e.name,
          );
          expect(NodeId.unlockerOf(zone, e), isNull, reason: e.name);
        }
        // every unlock is on exactly one node
        final unlocks = zone.nodeUnlocks;
        expect(unlocks.toSet().length, unlocks.length);
        expect(
          unlocks.any((e) => e.definition is FirePitEntityDefinition),
          isFalse,
        );
      });

      test('${zone.name} has at most one hidden node', () {
        expect(areas.where((n) => n.definition.hidden).length, lessThan(2));
      });

      test('${zone.name}: each entity\'s mapped Σ is in its band', () {
        final sums = <EntityId, double>{};
        final bands = <EntityId, NodeBand>{};
        for (final n in areas) {
          for (final r in n.definition.rates) {
            sums[r.entity] = (sums[r.entity] ?? 0) + r.scale;
            expect(
              bands.putIfAbsent(r.entity, () => r.band!),
              r.band,
              reason: '${r.entity.name} keeps one band in ${zone.name}',
            );
          }
        }
        for (final MapEntry(:key, :value) in sums.entries) {
          final range = switch (bands[key]!) {
            NodeBand.COMMON => (3.0, 5.0),
            NodeBand.LESS_COMMON => (1.0, 2.0),
            NodeBand.UNCOMMON => (0.75, 1.0),
          };
          expect(value, inInclusiveRange(range.$1, range.$2), reason: key.name);
        }
      });

      test('${zone.name}: every road out has one road node, gated right', () {
        for (final to in ZoneTravelGraph.neighbours(zone)) {
          final here = NodeId.roadNode(zone, to);
          final there = NodeId.roadNode(to, zone);
          expect(here != null || there != null, isTrue, reason: to.name);
          expect(here != null && there != null, isFalse, reason: to.name);
          if (here != null) {
            expect(
              here.definition.unlockLevel,
              greaterThanOrEqualTo(to.definition.explorationLevel),
            );
          }
        }
      });
    }
  });

  group('mapping budget (§9)', () {
    for (final zone in authored) {
      test('${zone.name} maps on-level in its minutes', () {
        final seconds =
            nodes.exploresToMap(zone) * NodeService.referenceActionSeconds;
        expect(seconds / 60, closeTo(zone.definition.mapMinutes, 1e-6));
      });

      test('${zone.name}: its first node falls inside a minute', () {
        final first = NodeId.inZone(zone)
            .where((n) => !n.definition.isRoad)
            .map(
              (n) =>
                  nodes.exploresToFind(n) * NodeService.referenceActionSeconds,
            )
            .reduce(min);
        expect(first, lessThanOrEqualTo(60));
      });

      test('${zone.name}: mapping it pays its xp band, 60/40', () {
        final band = nodes.mapBandXp(zone);
        final table = SkillData.xpTableFor(99);
        expect(
          band,
          table[zone.definition.mapXpToLevel] -
              table[zone.definition.explorationLevel],
        );
        final perExplore = nodes.xpPerExplore(zone) * nodes.exploresToMap(zone);
        final finds = NodeId.inZone(
          zone,
        ).fold<double>(0, (s, n) => s + nodes.findXp(n)!);
        expect(perExplore, closeTo(band * 0.6, 1e-6));
        expect(finds, closeTo(band * 0.4, 1e-6));
      });
    }

    test('a zone off the budget keeps its own numbers', () {
      expect(nodes.mapBandXp(ZoneId.REEDWATER_VALE), 0);
      expect(
        nodes.xpPerExplore(ZoneId.REEDWATER_VALE),
        ZoneId.REEDWATER_VALE.definition.xpPerExplore,
      );
      expect(nodes.findXp(NodeId.REEDWATER_TOAD_POOLS), isNull);
      expect(
        nodes.exploresPerDiscoveryIn(ZoneId.REEDWATER_VALE),
        NodeService.exploresPerDiscovery,
      );
    });

    test('the zone meter fills with progress, roads included', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      expect(nodes.mappedFraction(zone, world), 0);
      const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
      final target = nodes
          .targets(zone, world, 999)
          .firstWhere((t) => t.node == cellar);
      nodes.applyDamage(zone, world, target, target.maxHp ~/ 2, t0);
      final half = nodes.mappedFraction(zone, world);
      expect(half, greaterThan(0));
      find(zone, world, cellar);
      expect(nodes.mappedFraction(zone, world), greaterThan(half));
      for (final n in NodeId.inZone(ZoneId.TUTORIAL_FARM)) {
        if (n == cellar) continue;
        find(zone, world, n);
      }
      expect(nodes.mappedFraction(zone, world), closeTo(1, 1e-9));
    });
  });

  group('unlocks (§2.4)', () {
    test('a new game\'s meadow has its firepit and stall, nothing else', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      expect(zone.permanentEntities.map((e) => e.id).toSet(), {
        ...ZoneId.TUTORIAL_FARM.definition.permanentEntities,
      });
      expect(
        zone.permanentEntities.map((e) => e.id),
        isNot(contains(EntityId.ANVIL)),
      );
    });

    test('finding a node puts its station there, and a load keeps it', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      expect(zone.permanentEntities.map((e) => e.id), contains(EntityId.ANVIL));
      // permanent entities are rebuilt from the catalog on load
      final factory = GameSessionFactory();
      final catalogs = factory.catalog1();
      final json = session.saveGameData.toJson();
      session.dispose();
      final reloaded = factory.create(
        save: SaveGameData.fromJson(json),
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
      final back = reloaded.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      expect(back.permanentEntities.map((e) => e.id), contains(EntityId.ANVIL));
      expect(
        back.permanentEntities.map((e) => e.id),
        isNot(contains(EntityId.TANNERY)),
      );
      reloaded.dispose();
    });

    test('a dungeon node puts its door up, as a permanent entrance', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_GRAINERY_YARD);
      expect(
        zone.permanentEntities.map((e) => e.id),
        contains(EntityId.GRAINERY_ENTRANCE),
      );
      expect(
        nodes.typeRegenPerMinute(zone, EntityId.ROTWOOD_SCARECROW),
        greaterThan(0),
      );
    });

    // the dev dungeon: the Goblin Camp, the one live transient camp, is
    // switched off
    test('a transient camp is a discovery, raised again by surveys', () {
      final world = freshWorld();
      final forest = world.zones[ZoneId.DEV_DUNGEON_TESTING]!;
      const camp = NodeId.DEV_DUNGEON_ENTRANCE;
      find(forest, world, camp);
      expect(
        forest.discoveredEntities.map((e) => e.id),
        contains(EntityId.DEV_DUNGEON_ENTRANCE),
      );
      // cleared: a survey can raise a fresh one, and only while none stands
      forest.discoveredEntities.removeWhere(
        (e) => e.id == EntityId.DEV_DUNGEON_ENTRANCE,
      );
      var raised = 0;
      final rng = Random(3);
      for (var i = 0; i < 400; i++) {
        final t = nodes.nodeTarget(forest, camp)!;
        final e = nodes.applyDamage(
          forest,
          world,
          t,
          t.remaining,
          t0,
          rng: rng,
        );
        if (e?.rearmed != null) raised++;
      }
      expect(raised, 1);
      expect(
        forest.discoveredEntities.where((e) => e.id == EntityId.DEV_DUNGEON_ENTRANCE),
        hasLength(1),
      );
    });
  });

  group('saves', () {
    test('an old save keeps the stations it had, and retired finds', () {
      final json = {
        'id': 'TUTORIAL_FARM',
        'name': 'Southglen Meadow',
        'permanentEntities': [
          {'id': 'ANVIL'},
          {'id': 'TRANQUIL_POND'},
          {'id': 'TANNERY'},
          {'id': 'FIREPIT'},
          {'id': 'GRAINERY_ENTRANCE'},
        ],
        'discoveredEntities': <dynamic>[],
        'nodes': {
          'SOUTHGLEN_GRAIN_LOFT': {
            'found': true,
            'damage': 0,
            'upgrades': {
              'CHICKEN': {'bonus': 0.25, 'best': 'EPIC', 'count': 1},
            },
          },
          'SOUTHGLEN_WINDBREAK_ROW': {'damage': 9},
        },
      };
      final zone = Zone.fromJson(json);
      for (final n in [
        NodeId.SOUTHGLEN_FIELDSTONE_QUARRY,
        NodeId.SOUTHGLEN_MILLSTREAM_BANK,
        NodeId.SOUTHGLEN_LOWER_PASTURE,
        NodeId.SOUTHGLEN_GRAINERY_YARD,
        // the Grain Loft is retired: its find is the Hen House's
        NodeId.SOUTHGLEN_HEN_HOUSE,
      ]) {
        expect(zone.nodes[n]?.discovered, isTrue, reason: n.name);
      }
      expect(zone.nodes.containsKey(NodeId.SOUTHGLEN_GRAIN_LOFT), isFalse);
      // a retired node never found is simply dropped
      expect(zone.nodes.containsKey(NodeId.SOUTHGLEN_HEDGEROW), isFalse);
      // per-node upgrades are the zone's now
      expect(zone.upgrades[EntityId.CHICKEN]?.bonus, 0.25);
      expect(zone.upgrades[EntityId.CHICKEN]?.best, Rarity.EPIC);
      // and they round-trip
      final back = Zone.fromJson(zone.toJson());
      expect(back.upgrades[EntityId.CHICKEN]?.bonus, 0.25);
    });

    test('a road known from the far end loads its road node as found', () {
      final world = freshWorld();
      world.discoverRoad(ZoneId.SOUTHWOOD_FOREST, ZoneId.REEDWATER_VALE);
      final forest = world.zones[ZoneId.SOUTHWOOD_FOREST]!;
      expect(
        nodes
            .targets(forest, world, 999)
            .where((t) => t.node == NodeId.SOUTHWOOD_ROAD_TO_REEDWATER),
        isEmpty,
      );
      expect(
        forest.nodes[NodeId.SOUTHWOOD_ROAD_TO_REEDWATER]?.discovered,
        isTrue,
      );
    });
  });

  group('surveys and stakes (§7)', () {
    test('survey material rolls read base rates, never stakes', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const hens = NodeId.SOUTHGLEN_HEN_HOUSE;
      find(zone, world, hens);
      final before = nodes.materialRollsPerSurvey(hens);
      expect(before, greaterThan(0));
      expect(
        before,
        closeTo(
          nodes.surveySeconds(hens) /
              60 *
              nodes.regenPerMinute(hens) *
              NodeService.surveyYield,
          1e-9,
        ),
      );
      for (var i = 0; i < 20; i++) {
        nodes.applyStake(zone, EntityId.CHICKEN, Rarity.LEGENDARY, t0);
      }
      expect(nodes.materialRollsPerSurvey(hens), before);
      // and the entity each roll draws on follows base rates too
      final rng = Random(2);
      final drawn = <EntityId, int>{};
      for (var i = 0; i < 20000; i++) {
        final e = nodes.rollMaterialEntity(hens, rng)!;
        drawn[e] = (drawn[e] ?? 0) + 1;
      }
      final share = drawn[EntityId.CHICKEN]! / 20000;
      final expected =
          nodes.rateOf(hens, EntityId.CHICKEN) / nodes.regenPerMinute(hens);
      expect(share, closeTo(expected, 0.02));
    });

    test('a scouting map reads the upgraded rate', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      final system = session.explorationSystem;
      find(zone, world, NodeId.SOUTHGLEN_HEN_HOUSE);
      int grown() => system
          .scoutZone(
            zoneId: ZoneId.TUTORIAL_FARM,
            worldState: world,
            span: const Duration(hours: 12),
            at: t0,
          )!
          .entities
          .firstWhere((s) => s.id == EntityId.CHICKEN)
          .count;
      final plain = grown();
      nodes.applyStake(zone, EntityId.CHICKEN, Rarity.LEGENDARY, t0);
      expect(grown(), greaterThan(plain));
      session.dispose();
    });

    test('a stake from the bag grows the rate picked, and is spent', () {
      final session = buildSession();
      final save = session.saveGameData;
      final zone = save.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      final system = session.explorationSystem;
      final stake = SurveyStakes.stakeOf(ZoneId.TUTORIAL_FARM, Rarity.RARE)!;
      expect(SurveyStakes.zoneFor(stake), ZoneId.TUTORIAL_FARM);
      save.inventoryData.itemMap[stake] = 2;

      // nothing found yet: nothing to drive it into
      expect(system.stakeTargets(stake, save.worldData), isEmpty);
      expect(
        system.useSurveyStake(
          id: stake,
          entity: EntityId.CHICKEN,
          worldState: save.worldData,
          inventory: save.inventoryData,
        ),
        isFalse,
      );
      expect(save.inventoryData.itemMap[stake], 2);

      find(zone, save.worldData, NodeId.SOUTHGLEN_HEN_HOUSE);
      final before = nodes.typeRegenPerMinute(zone, EntityId.CHICKEN);
      final preview = system
          .stakeTargets(stake, save.worldData)
          .firstWhere((t) => t.entity == EntityId.CHICKEN);
      expect(preview.before, closeTo(before, 1e-9));
      expect(preview.after, closeTo(before * 1.10, 1e-9));
      expect(
        system.useSurveyStake(
          id: stake,
          entity: EntityId.CHICKEN,
          worldState: save.worldData,
          inventory: save.inventoryData,
        ),
        isTrue,
      );
      expect(save.inventoryData.itemMap[stake], 1);
      expect(
        nodes.typeRegenPerMinute(zone, EntityId.CHICKEN),
        closeTo(before * 1.10, 1e-9),
      );
      session.dispose();
    });

    test('every zone with nodes has a full ladder of stakes', () {
      for (final zone in ZoneId.values) {
        if (NodeId.inZone(zone).isEmpty || zone.name.startsWith('DEV')) {
          continue;
        }
        for (final r in Rarity.values) {
          if (r == Rarity.JUNK) continue;
          final id = SurveyStakes.stakeOf(zone, r);
          expect(id, isNotNull, reason: '${zone.name} ${r.name}');
          expect(id!.definition.quality, r);
          expect(
            id.definition.description,
            contains(SurveyStakeItemDefinition.useTextFor(r)),
          );
        }
      }
    });

    test('a survey pays materials, a stake now and then, never coins', () {
      final session = buildSession();
      final save = session.saveGameData;
      final world = save.worldData;
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const hens = NodeId.SOUTHGLEN_HEN_HOUSE;
      find(zone, world, hens);
      session.worldController.exploreNode(hens);
      final result = session.explorationSystem.explore(
        playerState: save.playerData,
        worldState: world,
        playerInventory: save.inventoryData,
        numTimesToExplore: 5000,
        offline: true,
        rng: Random(4),
      );
      final ids = result.items.map((s) => s.id).toSet();
      expect(ids, isNot(contains(ItemId.COINS)));
      expect(ids, contains(ItemId.CHICKEN_MEAT));
      expect(ids.where(SurveyStakes.isStake), isNotEmpty);
      final surveys = result.events
          .where((e) => e.kind == ExploreTargetKind.explore)
          .toList();
      expect(surveys, isNotEmpty);
      // rolls a survey, whole, with the rest carried on
      final rolls = surveys.fold<int>(0, (s, e) => s + e.materialRolls);
      expect(
        rolls,
        closeTo(surveys.length * nodes.materialRollsPerSurvey(hens), 1.0),
      );
      session.dispose();
    });
  });
}
