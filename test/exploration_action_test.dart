import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/action_result.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/encounter_service.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/services/path_discovery_service.dart';
import 'package:rpg/systems/exploration_system.dart';

import 'support/explore_nodes.dart';

/// The explore action (design/EXPLORATION_NODES.md): a fishing cast at the
/// selected node. It misses, or lands and rolls one entry off the node's
/// table for every node hitpoints' worth of damage. Each roll is a
/// discovery: the entity's rate on the node rises by its base, and a minute
/// of the new rate stands in the zone at once. A landed action pays the
/// node's xp once; every action rolls once for a hidden cache.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final t0 = DateTime(2026, 12, 5, 12);
  const zoneId = ZoneId.TUTORIAL_FARM;
  const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;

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

  void setLevel(GameSession session, int level) {
    final skill =
        session.saveGameData.playerData.skillData[SkillId.EXPLORATION]!;
    skill.xp = skill.xpTable[level];
  }

  double xpOf(GameSession s) =>
      s.saveGameData.playerData.skillData[SkillId.EXPLORATION]!.xp;

  Zone zoneOf(GameSession s) => s.saveGameData.worldData.zones[zoneId]!;

  ExploreResult explore(
    GameSession s, {
    int count = 1,
    bool offline = false,
    Random? rng,
  }) {
    final r = s.explorationSystem.explore(
      playerState: s.saveGameData.playerData,
      worldState: s.saveGameData.worldData,
      playerInventory: s.saveGameData.inventoryData,
      numTimesToExplore: count,
      offline: offline,
      at: t0,
      rng: rng,
    );
    return r;
  }

  /// Seeds whose first live action on [node] misses, and lands.
  ({int miss, int land}) seedsFor(GameSession s, NodeId node) {
    int? miss;
    int? land;
    for (var seed = 0; seed < 500 && (miss == null || land == null); seed++) {
      final probe = buildSession();
      setLevel(probe, 1);
      zoneOf(probe).pickedTarget = NodeService.keyOf(node);
      final r = explore(probe, rng: Random(seed));
      if (r.landed == 0) {
        miss ??= seed;
      } else {
        land ??= seed;
      }
      probe.dispose();
    }
    return (miss: miss!, land: land!);
  }

  group('one action', () {
    test('a miss pays no xp and discovers nothing', () {
      final s = buildSession();
      setLevel(s, 1);
      zoneOf(s).pickedTarget = NodeService.keyOf(cellar);
      final seeds = seedsFor(s, cellar);
      final before = xpOf(s);
      final r = explore(s, rng: Random(seeds.miss));
      expect(r.missed, isTrue);
      expect(r.damage, 0);
      expect(r.discoveries, isEmpty);
      expect(xpOf(s), before);
      expect(zoneOf(s).nodes[cellar]?.total ?? 0, 0);
      s.dispose();
    });

    test(
      'a landed action rolls its fractional discoveries and pays xp once',
      () {
        final s = buildSession();
        // a strong explorer at a weak node: most actions roll several
        setLevel(s, 60);
        zoneOf(s).pickedTarget = NodeService.keyOf(cellar);
        final nodes = s.explorationSystem.nodeService;
        var multi = false;
        for (var seed = 0; seed < 40; seed++) {
          final before = xpOf(s);
          final r = explore(s, rng: Random(seed));
          if (r.landed == 0) continue;
          final x = nodes.discoveriesFor(cellar, r.damage, 60);
          expect(
            r.discoveries.length,
            anyOf(x.floor(), x.floor() + 1),
            reason: 'damage ${r.damage} is worth $x',
          );
          if (r.discoveries.length > 1) multi = true;
          // xp per action, never per discovery
          expect(xpOf(s) - before, closeTo(nodes.xpOf(cellar), 1e-9));
          expect(r.xp, nodes.xpOf(cellar));
        }
        expect(multi, isTrue);
        s.dispose();
      },
    );

    test('each discovery adds the base rate and stands a minute of it', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = zoneOf(s);
      final nodes = s.explorationSystem.nodeService;
      // the cellar's first rat entry: each of its discoveries adds its base
      const rat = NodeEntry(EntityId.FIELD_RAT);
      final base = nodes.baseRateAt(cellar, rat);
      expect(nodes.rateAt(cellar, rat), 0);

      for (var i = 1; i <= 4; i++) {
        final pool = nodes.poolFor(zone, EntityId.FIELD_RAT, create: true)!;
        final before = pool.count;
        final grant = nodes.discover(zone, world, cellar, rat, t0);
        final rate = nodes.rateAt(cellar, rat, state: zone.nodes[cellar]);
        expect(rate, closeTo(base * i, 1e-9));
        // a minute of the new rate, rounded up
        expect(grant, (base * i).ceil());
        expect(pool.count, before + grant);
      }
      expect(world.seenEntities, contains(EntityId.FIELD_RAT));
      s.dispose();
    });

    test('a duplicate entry adds its weight to one shared count', () {
      // any node whose table names an entity twice
      final dup = NodeId.values.where(
        (n) =>
            n.definition.entities.length > n.definition.entities.toSet().length,
      );
      final nodes = NodeService();
      for (final n in dup) {
        for (final e in NodeService.entitiesOf(n)) {
          final weight = n.definition.rates
              .where((r) => r.entity == e)
              .fold<double>(0, (a, r) => a + r.scale);
          final total = n.definition.rates.fold<double>(
            0,
            (a, r) => a + r.scale,
          );
          expect(nodes.chanceOf(n, e), closeTo(weight / total, 1e-9));
        }
      }
      // and rolling it many times splits by weight
      final rolls = nodes.rollEntries(cellar, 1000, Random(1));
      for (final e in NodeService.entriesOf(cellar)) {
        expect(
          rolls[e]! / 1000,
          closeTo(nodes.chanceAt(cellar, e), 0.01),
          reason: e.key,
        );
      }
    });

    test('the cache roll is per action, its tier by the node defence', () {
      final s = buildSession();
      setLevel(s, 60);
      zoneOf(s).pickedTarget = NodeService.keyOf(cellar);
      ExplorationSystem.cacheChancePerAction = 1;
      addTearDown(() => ExplorationSystem.cacheChancePerAction = 0.02);
      final r = explore(s, rng: Random(3));
      // one cache, however many entries the action rolled
      expect(r.caches, 1);
      final cache = ExplorationSystem.cacheForNode(
        s.explorationSystem.nodeService,
        cellar,
      );
      expect(
        (cache!.definition as HiddenCacheEntityDefinition).tier,
        HiddenCacheEntityDefinition.tierForZoneLevel(
          s.explorationSystem.nodeService.defenceOf(cellar),
        ),
      );
      final standing = zoneOf(
        s,
      ).discoveredEntities.whereType<HiddenCacheEntity>().single;
      expect(standing.count, 1);
      s.dispose();
    });

    test('nothing else pays out: no items, no maps', () {
      final s = buildSession();
      setLevel(s, 60);
      zoneOf(s).pickedTarget = NodeService.keyOf(cellar);
      final before = Map.of(s.saveGameData.inventoryData.itemMap);
      for (var seed = 0; seed < 50; seed++) {
        explore(s, rng: Random(seed));
      }
      expect(s.saveGameData.inventoryData.itemMap, before);
      s.dispose();
    });

    test('a node far above the player can be explored', () {
      final s = buildSession();
      setLevel(s, 1);
      const pasture = NodeId.SOUTHGLEN_NORTH_PASTURE;
      expect(pasture.definition.defence, greaterThan(1));
      zoneOf(s).pickedTarget = NodeService.keyOf(pasture);
      expect(explore(s, rng: Random(1)).node, pasture);
      s.dispose();
    });

    test('with none picked, the lowest defence is explored', () {
      final s = buildSession();
      setLevel(s, 60);
      zoneOf(s).pickedTarget = null;
      final lowest = NodeService.explorable(
        ZoneId.TUTORIAL_FARM,
      ).map((n) => n.definition.defence).reduce(min);
      expect(explore(s, rng: Random(1)).node!.definition.defence, lowest);
      s.dispose();
    });
  });

  group('fully explored', () {
    test('a node is uncovered once every entity is discovered', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = zoneOf(s);
      final nodes = s.explorationSystem.nodeService;
      final fed = NodeService.entriesOf(cellar);
      for (final e in fed) {
        expect(NodeService.isUncovered(zone, cellar), isFalse);
        nodes.discover(zone, world, cellar, e, t0);
      }
      expect(NodeService.isUncovered(zone, cellar), isTrue);
      // one find each is far from capped
      expect(NodeService.isCompleted(zone, cellar), isFalse);
      s.dispose();
    });

    test('a node is fully explored once every entry is capped', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = zoneOf(s);
      final fed = NodeService.entriesOf(cellar);
      exploreNodeFully(zone, world, cellar, times: NodeState.discoveryCap - 1);
      expect(NodeService.isCompleted(zone, cellar), isFalse);
      exploreNodeFully(zone, world, cellar, times: NodeState.discoveryCap);
      expect(NodeService.isCompleted(zone, cellar), isTrue);
      expect(fed.every(zone.nodes[cellar]!.isCapped), isTrue);
      s.dispose();
    });

    test('exploring never opens the dungeon: only its key does', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = zoneOf(s);
      // every node uncovered is only a quarter of the way
      for (final n in NodeService.explorable(zoneId)) {
        exploreNodeFully(zone, world, n);
      }
      expect(NodeService.zonePercent(zone), 25);
      expect(world.dungeonOpen(zoneId), isFalse);
      exploreZoneTo(zone, 100);
      expect(world.dungeonOpen(zoneId), isFalse);
      world.dungeonKeys.add(zoneId);
      expect(world.dungeonOpen(zoneId), isTrue);
      s.dispose();
    });

    test('roads read the zone explored percent', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = zoneOf(s);
      expect(PathDiscoveryService.percentExplored(zoneId, world), 0);
      s.explorationSystem.nodeService.discover(
        zone,
        world,
        cellar,
        NodeService.entriesOf(cellar).first,
        t0,
      );
      expect(
        PathDiscoveryService.percentExplored(zoneId, world),
        NodeService.zonePercent(zone),
      );
      exploreZoneTo(zone, 50);
      expect(PathDiscoveryService.percentExplored(zoneId, world), 50);
      s.dispose();
    });
  });

  group('rate growth', () {
    test('a node reaches its full rate over many discoveries, not one', () {
      final nodes = NodeService();
      final state = NodeState.ofEntities({EntityId.FIELD_RAT: 1});
      final one = nodes.rateOf(cellar, EntityId.FIELD_RAT, state: state);
      state.discoveries[const NodeEntry(EntityId.FIELD_RAT)] = NodeService
          .discoveriesToFullRate
          .round();
      final full = nodes.rateOf(cellar, EntityId.FIELD_RAT, state: state);
      expect(one * NodeService.discoveriesToFullRate, closeTo(full, 1e-9));
      // a rat's full rate on the cellar is a few a minute; one discovery
      // adds a small share of it
      expect(one, lessThan(0.1));
      expect(full, greaterThan(1));
    });

    test('every discovery still stands at least one in the zone', () {
      expect(NodeService.grantFor(0.028), 1);
    });
  });

  group('regen cap', () {
    test('a pool stops at 8 hours of the zone rate over all nodes', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = zoneOf(s);
      final nodes = s.explorationSystem.nodeService;
      // two nodes feeding rats
      exploreNodeFully(zone, world, cellar, now: t0);
      exploreNodeFully(
        zone,
        world,
        NodeId.SOUTHGLEN_FIELDSTONE_QUARRY,
        now: t0,
      );
      final rate = nodes.typeRegenPerMinute(zone, EntityId.FIELD_RAT);
      expect(
        rate,
        closeTo(
          nodes.baseRateOf(cellar, EntityId.FIELD_RAT) +
              nodes.baseRateOf(
                NodeId.SOUTHGLEN_FIELDSTONE_QUARRY,
                EntityId.FIELD_RAT,
              ),
          1e-9,
        ),
      );
      nodes.settle(zone, t0.add(const Duration(days: 2)));
      expect(
        nodes.poolFor(zone, EntityId.FIELD_RAT)!.count,
        (rate * 60 * 8).floor(),
      );
      s.dispose();
    });
  });

  group('offline', () {
    test('a batch lands what live actions would, on average', () {
      // the same 400 actions, one at a time and as one offline batch
      ({int landed, int discoveries}) run(bool offline) {
        final s = buildSession();
        setLevel(s, 20);
        zoneOf(s).pickedTarget = NodeService.keyOf(cellar);
        var landed = 0;
        var discoveries = 0;
        if (offline) {
          final r = explore(s, count: 400, offline: true, rng: Random(7));
          landed = r.landed;
          discoveries = r.discoveries.length;
        } else {
          // the batch settles at the level it starts at, so the live run
          // holds it there: otherwise its xp levels it up as it goes, and
          // the out-level bonus grows with it
          final rng = Random(1000);
          for (var i = 0; i < 400; i++) {
            setLevel(s, 20);
            final r = explore(s, rng: rng);
            landed += r.landed;
            discoveries += r.discoveries.length;
          }
        }
        s.dispose();
        return (landed: landed, discoveries: discoveries);
      }

      final live = run(false);
      final batch = run(true);
      expect(batch.landed, closeTo(live.landed, live.landed * 0.15));
      expect(
        batch.discoveries,
        closeTo(live.discoveries, live.discoveries * 0.15),
      );
    });

    test('a batch pays the node xp for each landed action', () {
      final s = buildSession();
      setLevel(s, 20);
      zoneOf(s).pickedTarget = NodeService.keyOf(cellar);
      final before = xpOf(s);
      final r = explore(s, count: 200, offline: true, rng: Random(2));
      expect(
        xpOf(s) - before,
        closeTo(r.landed * s.explorationSystem.nodeService.xpOf(cellar), 1e-6),
      );
      s.dispose();
    });
  });

  group('xp', () {
    test('exploration xp is halved twice: 1.5 explores\' worth an action', () {
      expect(NodeService.xpPerSuccess, closeTo(1.5 / 0.7, 1e-12));
      // Reedwater pays 5 an explore: 11 a landed action, down from 43
      expect(NodeService().xpOf(NodeId.REEDWATER_TOAD_POOLS), 11);
    });

    test('an on-level explorer earns about 1.5 explores\' xp an action', () {
      // before the rework an action paid the zone's xp, plus a node
      // defeat's lump about every other action: about 6 explores' worth.
      // Now only landed actions pay, at parity 70% of them, and the
      // 2026-12-08 and 2026-12-26 nerfs halved it to 3, then 1.5
      final nodes = NodeService();
      for (final zone in ZoneId.values) {
        if (PathDiscoveryService.usesSignpost(zone)) continue;
        final rate = zone.definition.xpPerExplore;
        if (rate <= 0) continue;
        for (final n in NodeService.explorable(zone)) {
          if (n.definition.xp != null) continue;
          final d = nodes.defenceOf(n);
          final perAction =
              EncounterService().chanceToHit(d, d) * nodes.xpOf(n);
          expect(
            perAction,
            closeTo(rate * 1.5, rate * 1.5 * 0.25),
            reason: n.name,
          );
        }
      }
    });
  });

  group('discovery scaling', () {
    test('an on-level, bare-handed landed action averages one discovery', () {
      final nodes = NodeService();
      for (final n in NodeService.explorable(zoneId)) {
        final d = nodes.defenceOf(n);
        final swing = nodes.swingAt(n, attack: d, weaponDamage: 2);
        expect(swing.maxHit, nodes.hpOf(n), reason: n.name);
        expect(swing.hitsPerLanded, closeTo(1, 1e-9), reason: n.name);
      }
    });

    test('out-levelling a node pays by the square root', () {
      final nodes = NodeService();
      final d = nodes.defenceOf(cellar);
      expect(nodes.outLevelFactor(cellar, d), closeTo(1, 1e-12));
      expect(nodes.outLevelFactor(cellar, d * 4), closeTo(2, 1e-12));
      expect(nodes.outLevelFactor(cellar, d * 2), closeTo(sqrt(2), 1e-12));
    });

    test('higher Exploration rolls more discoveries a landed action', () {
      final nodes = NodeService();
      const n = NodeId.SOUTHGLEN_ROOT_CELLAR;
      final d = nodes.defenceOf(n);
      double at(int level) =>
          nodes.swingAt(n, attack: level, weaponDamage: 2).hitsPerLanded;
      expect(at(d * 2), greaterThan(at(d) * 1.4));
      expect(at(d * 3), greaterThan(at(d * 2)));
    });

    test(
      'a damage that is not a whole number of discoveries rounds by chance',
      () {
        final rng = Random(7);
        var sum = 0;
        const rolls = 20000;
        for (var i = 0; i < rolls; i++) {
          final n = NodeService.wholeDiscoveries(2.4, rng);
          expect(n, anyOf(2, 3));
          sum += n;
        }
        expect(sum / rolls, closeTo(2.4, 0.02));
        expect(NodeService.wholeDiscoveries(0, rng), 0);
        expect(NodeService.wholeDiscoveries(3, rng), 3);
      },
    );

    test('a miss is worth nothing', () {
      expect(NodeService().discoveriesFor(cellar, 0, 99), 0);
    });
  });

  group('the exploration tool slot', () {
    test('exploration has its own tool tile', () {
      expect(InventoryData.toolSkills, contains(SkillId.EXPLORATION));
    });

    test('a compass raises the max hit, and so the finds per action', () {
      final s = buildSession();
      setLevel(s, 10);
      final swingBare = s.explorationSystem.swingAt(
        s.saveGameData.playerData,
        cellar,
      );
      final compass = ItemId.STEEL_COMPASS.build() as EquipmentItem;
      s.saveGameData.playerData.equipmentData.equipedTools[SkillId
              .EXPLORATION] =
          compass;
      final swingCompass = s.explorationSystem.swingAt(
        s.saveGameData.playerData,
        cellar,
      );
      expect(swingCompass.maxHit, greaterThan(swingBare.maxHit));
      expect(
        swingCompass.hitsPerLanded,
        greaterThanOrEqualTo(swingBare.hitsPerLanded),
      );
      s.dispose();
    });
  });
}
