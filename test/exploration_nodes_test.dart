import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/encounter_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/services/path_discovery_service.dart';

import 'support/explore_nodes.dart';

/// design/EXPLORATION_NODES.md: zones are named nodes, each a drop table of
/// entities; each discovery of an entity raises the node's rate for it by
/// its base, and a zone's farm pools grow at the total over its nodes, up
/// to 8 hours of growth. The explore action itself is in
/// exploration_action_test.dart.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final nodes = NodeService();
  final t0 = DateTime(2026, 11, 27, 12);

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

  WorldData freshWorld() {
    final factory = GameSessionFactory();
    return factory.newGame(factory.catalog1()).worldData;
  }

  /// Discovers every entity on [node] in [zone] once, at [t0].
  void find(Zone zone, WorldData world, NodeId node) =>
      exploreNodeFully(zone, world, node, nodes: nodes, now: t0);

  group('catalog', () {
    test('every zone that explores has a node for every entity it lists', () {
      for (final zone in ZoneId.values) {
        final def = zone.definition;
        if (PathDiscoveryService.usesSignpost(zone)) continue;
        final covered = {
          for (final n in NodeId.inZone(zone)) ...n.definition.entities,
        };
        for (final e in def.discoverableEntities) {
          if (e.id.definition is HiddenCacheEntityDefinition) continue;
          expect(
            covered,
            contains(e.id),
            reason: '${zone.name} lists ${e.id.name} but has no node for it',
          );
        }
      }
    });

    test('every node stands in its zone, under a name unique there', () {
      for (final zone in ZoneId.values) {
        final listed = zone.definition.definedEntityIds;
        final names = <String>{};
        for (final n in NodeId.inZone(zone)) {
          for (final e in n.definition.entities) {
            expect(listed, contains(e), reason: n.name);
          }
          expect(names.add(n.definition.name), isTrue, reason: n.name);
        }
      }
    });

    test('every node has defence, hitpoints, xp and a rate per entity', () {
      for (final n in NodeId.values) {
        if (NodeService.isDungeon(n)) continue;
        expect(nodes.defenceOf(n), greaterThan(0), reason: n.name);
        expect(nodes.hpOf(n), greaterThan(0), reason: n.name);
        expect(nodes.xpOf(n), greaterThanOrEqualTo(0), reason: n.name);
        var chances = 0.0;
        for (final e in NodeService.entitiesOf(n)) {
          expect(nodes.baseRateOf(n, e), greaterThan(0), reason: n.name);
          chances += nodes.chanceOf(n, e);
        }
        expect(chances, closeTo(1, 1e-9), reason: n.name);
      }
    });

    test('a zone has one node per entity, each feeding 2 to 5', () {
      const devZones = {ZoneId.DEV_FOREST, ZoneId.DEV_DUNGEON_TESTING};
      // zones restocked to 3–6 entries a node, an entity written more than
      // once counting each time; the rest still hold 2–5 distinct entities
      // until their pass
      const restocked = {
        ZoneId.TUTORIAL_FARM,
        ZoneId.SOUTHWOOD_FOREST,
        ZoneId.REEDWATER_VALE,
        ZoneId.MUDMOUTH_DELTA,
        ZoneId.SALTWIND_COAST,
        ZoneId.DARKWOOD_FOREST,
        ZoneId.SWAMP,
      };
      for (final zone in ZoneId.values) {
        if (devZones.contains(zone)) continue;
        final farm = NodeService.explorable(zone);
        if (farm.isEmpty) continue;
        final heads = farm.map((n) => n.definition.entity).toList();
        expect(heads.toSet().length, heads.length, reason: zone.name);
        for (final n in farm) {
          expect(
            restocked.contains(zone)
                ? n.definition.rates.length
                : n.definition.entities.toSet().length,
            restocked.contains(zone)
                ? inInclusiveRange(3, 6)
                : inInclusiveRange(2, 5),
            reason: n.name,
          );
          // everything a node feeds is some node's headline in the zone,
          // but for Southglen, whose tree rides on the Hedgerow and the
          // Orchard rather than heading a node of its own
          if (zone == ZoneId.TUTORIAL_FARM) continue;
          expect(
            heads,
            containsAll(n.definition.entities.toSet()),
            reason: n.name,
          );
        }
      }
    });

    test('a node set to its own stats keeps them', () {
      // hp and xp are derived unless the node sets them
      for (final n in NodeId.values) {
        final d = n.definition;
        if (NodeService.isDungeon(n)) continue;
        expect(nodes.defenceOf(n), d.defence, reason: n.name);
        if (d.hp != null) expect(nodes.hpOf(n), d.hp);
        if (d.xp != null) expect(nodes.xpOf(n), d.xp);
      }
    });

    test('no node is easier than its zone', () {
      for (final n in NodeId.values) {
        if (NodeService.isDungeon(n)) continue;
        expect(
          n.definition.defence,
          greaterThanOrEqualTo(n.definition.zone.definition.explorationLevel),
          reason: n.name,
        );
      }
    });
  });

  group('regen and the farm pool', () {
    test('a pool grows at the zone rate, a part-period kept', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT)!;
      final base = pool.count;
      final period = nodes.typePeriod(zone, EntityId.FIELD_RAT)!;
      nodes.settle(zone, t0.add(period * 2));
      expect(pool.count, base + 2);
      // a part-period already waited is kept
      nodes.settle(zone, t0.add(period * 2.5));
      expect(pool.count, base + 2);
      nodes.settle(zone, t0.add(period * 3));
      expect(pool.count, base + 3);
    });

    test('every node found speeds the same pool up', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
      find(zone, world, NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT)!;
      final base = pool.count;
      // the cellar's rate and the quarry's, added together
      expect(
        nodes.typeRegenPerMinute(zone, EntityId.FIELD_RAT),
        closeTo(
          nodes.rateOf(
                NodeId.SOUTHGLEN_ROOT_CELLAR,
                EntityId.FIELD_RAT,
                state: zone.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR],
              ) +
              nodes.rateOf(
                NodeId.SOUTHGLEN_FIELDSTONE_QUARRY,
                EntityId.FIELD_RAT,
                state: zone.nodes[NodeId.SOUTHGLEN_FIELDSTONE_QUARRY],
              ),
          1e-9,
        ),
      );
      final period = nodes.typePeriod(zone, EntityId.FIELD_RAT)!;
      nodes.settle(zone, t0.add(period * 3 + const Duration(seconds: 1)));
      expect(pool.count, base + 3);
    });

    test('a pool stops at 8 hours of its rate', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
      // the discoveries' own grants put aside: regen alone from here
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT)!..count = 0;
      final rate = nodes.typeRegenPerMinute(zone, EntityId.FIELD_RAT);
      final cap = nodes.capOfType(zone, EntityId.FIELD_RAT);
      expect(cap, (rate * 60 * 8).floor());
      nodes.settle(zone, t0.add(const Duration(hours: 7)));
      expect(pool.count, lessThan(cap));
      nodes.settle(zone, t0.add(const Duration(hours: 48)));
      expect(pool.count, cap);
      expect(nodes.nextRegenOfType(zone, EntityId.FIELD_RAT), isNull);
    });

    test('an offline stretch kills up to stock plus regen, no more', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT)!..count = 0;
      final span = nodes.typePeriod(zone, EntityId.FIELD_RAT)! * 10;

      final lent = nodes.beginRegenWindow(zone, pool, span);
      expect(lent, 10);
      expect(pool.count, 10);
      // a farm fast enough to clear everything on offer
      pool.count = 0;
      nodes.endRegenWindow(zone, pool, lent, t0.add(span));
      expect(pool.count, 0);
    });

    test('a slow offline farm leaves the pool full, not overfull', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT)!;
      final cap = nodes.capOfType(zone, EntityId.FIELD_RAT);
      pool.count = cap;
      final span = nodes.typePeriod(zone, EntityId.FIELD_RAT)! * 10;
      final lent = nodes.beginRegenWindow(zone, pool, span);
      pool.count -= 2;
      nodes.endRegenWindow(zone, pool, lent, t0.add(span));
      expect(pool.count, cap);
    });

    test('stock banked over the cap is kept offline, less the kills', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT)!;
      final cap = nodes.capOfType(zone, EntityId.FIELD_RAT);
      pool.count = cap + 20;
      final span = nodes.typePeriod(zone, EntityId.FIELD_RAT)! * 10;
      final lent = nodes.beginRegenWindow(zone, pool, span);
      pool.count -= 5;
      nodes.endRegenWindow(zone, pool, lent, t0.add(span));
      expect(pool.count, cap + 15);
    });
  });

  group('farming waits for regen', () {
    test(
      'an empty gathering pool keeps the loop waiting instead of stopping',
      () {
        final session = buildSession();
        final world = session.saveGameData.worldData;
        final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
        find(zone, world, NodeId.SOUTHGLEN_ORCHARD);
        nodes.settle(zone, DateTime.now());
        final pool = nodes.poolFor(zone, EntityId.TREE)!;
        pool.count = 0;
        // emptied just now, so nothing has had time to regrow
        final now = DateTime.now();
        zone.regenClocks[EntityId.TREE] = now;
        nodes.settle(zone, now);

        final encounter = EncounterData()..entity = pool;
        encounter.isActive = true;
        final result = session.encounterSystem.executePlayerAction(
          playerState: session.saveGameData.playerData,
          encounter: encounter,
          worldState: world,
          playerInventory: session.saveGameData.inventoryData,
        );
        expect(result.waitingForRegen, isTrue);
        expect(result.actionsPerformed, 1);
        expect(
          session.encounterSystem.waitsForRegen(
            session.saveGameData.playerData,
            world,
            pool,
          ),
          isTrue,
        );
        session.dispose();
      },
    );
  });

  group('a fight waits at zero', () {
    test('an empty creature pool waits, then fights on when one regrows', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
      find(zone, world, loft);
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT)!;
      expect(pool, isA<CombatEntity>());
      final now = DateTime.now();
      pool.count = 0;
      zone.regenClocks[EntityId.FIELD_RAT] = now;
      nodes.settle(zone, now);
      expect(pool.count, 0);
      expect(
        session.encounterSystem.waitsForRegen(
          session.saveGameData.playerData,
          world,
          pool,
        ),
        isTrue,
      );
      final encounter = EncounterData()..entity = pool;
      encounter.isActive = true;
      final waiting = session.encounterSystem.executePlayerAction(
        playerState: session.saveGameData.playerData,
        encounter: encounter,
        worldState: world,
        playerInventory: session.saveGameData.inventoryData,
        at: now,
      );
      expect(waiting.waitingForRegen, isTrue);
      expect(waiting.damageDone, 0);

      // one grows back: the next swing lands on it
      final later = now.add(nodes.typePeriod(zone, EntityId.FIELD_RAT)!);
      final resumed = session.encounterSystem.executePlayerAction(
        playerState: session.saveGameData.playerData,
        encounter: encounter,
        worldState: world,
        playerInventory: session.saveGameData.inventoryData,
        at: later,
      );
      expect(pool.count + resumed.entitiesDefeated.length, greaterThan(0));
      expect(pool.hitpoints, lessThanOrEqualTo(pool.maxHitPoints));
      expect(resumed.actionsPerformed, 1);
      session.dispose();
    });

    test(
      'the loop keeps running at zero, and the empty stage never swings',
      () {
        final session = buildSession();
        final world = session.saveGameData.worldData;
        final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
        const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
        find(zone, world, loft);
        final pool = nodes.poolFor(zone, EntityId.FIELD_RAT)!;
        final encounters = session.encounterController;
        expect(encounters.startEncounterActionFor(pool), isTrue);
        final now = DateTime.now();
        pool.count = 0;
        zone.regenClocks[EntityId.FIELD_RAT] = now;
        nodes.settle(zone, now);
        final hp = session.saveGameData.playerData.hitpoints;
        encounters.doEncounterAction(1);
        expect(encounters.latestActionResult.waitingForRegen, isTrue);
        expect(encounters.isInCombat(), isTrue);
        final swings = encounters.entityAttackSequence;
        for (var i = 0; i < 5; i++) {
          encounters.onActionTimingFrame();
        }
        expect(encounters.entityAttackSequence, swings);
        expect(encounters.entityAttackProgress(), 0.0);
        expect(session.saveGameData.playerData.hitpoints, hp);
        session.dispose();
      },
    );
  });

  group('two entries for one entity', () {
    // Fieldstone Quarry holds two copper veins
    const quarry = NodeId.SOUTHGLEN_FIELDSTONE_QUARRY;
    const first = NodeEntry(EntityId.COPPER);
    const second = NodeEntry(EntityId.COPPER, 2);

    test('are two cells, keyed apart', () {
      final copper = NodeService.entriesOf(
        quarry,
      ).where((e) => e.entity == EntityId.COPPER);
      expect(copper, [first, second]);
      expect(first.key, 'COPPER');
      expect(second.key, 'COPPER#2');
      expect(NodeEntry.parse('COPPER#2'), second);
      expect(NodeEntry.parse('COPPER'), first);
    });

    test('each is found, and grows, on its own', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      nodes.discover(zone, world, quarry, first, t0);
      nodes.discover(zone, world, quarry, first, t0);
      final state = zone.nodes[quarry]!;
      expect(state.discoveriesAt(first), 2);
      expect(state.isFound(second), isFalse);
      // one vein found leaves the node unexplored
      expect(NodeService.isCompleted(zone, quarry), isFalse);
      expect(nodes.rateAt(quarry, second, state: state), 0);
      expect(nodes.rateAt(quarry, first, state: state), greaterThan(0));

      nodes.discover(zone, world, quarry, second, t0);
      expect(state.discoveriesAt(second), 1);
      expect(
        nodes.rateAt(quarry, second, state: state),
        closeTo(nodes.rateAt(quarry, first, state: state) / 2, 1e-12),
      );
    });

    test('both feed the zone\'s one copper pool', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      nodes.discover(zone, world, quarry, first, t0);
      nodes.discover(zone, world, quarry, second, t0);
      final state = zone.nodes[quarry]!;
      expect(
        nodes.rateOf(quarry, EntityId.COPPER, state: state),
        closeTo(
          nodes.rateAt(quarry, first, state: state) +
              nodes.rateAt(quarry, second, state: state),
          1e-12,
        ),
      );
      expect(
        nodes.typeRegenPerMinute(zone, EntityId.COPPER),
        closeTo(nodes.rateOf(quarry, EntityId.COPPER, state: state), 1e-12),
      );
      expect(
        zone.discoveredEntities.where((e) => e.id == EntityId.COPPER),
        hasLength(1),
      );
    });

    test('save apart, and an old save loads onto the first', () {
      final state = NodeState(discoveries: {first: 3, second: 1});
      final json = state.toJson();
      expect(json['discoveries'], {'COPPER': 3, 'COPPER#2': 1});
      final back = NodeState.tryFromJson(json)!;
      expect(back.discoveriesAt(first), 3);
      expect(back.discoveriesAt(second), 1);
      // a save from before entries were counted apart names the entity
      final old = NodeState.tryFromJson({
        'discoveries': {'COPPER': 4},
      })!;
      expect(old.discoveriesAt(first), 4);
      expect(old.isFound(second), isFalse);
    });
  });

  group('saves', () {
    test('discoveries, clocks and the pick survive a round trip', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
      nodes.discover(
        zone,
        world,
        NodeId.SOUTHGLEN_ROOT_CELLAR,
        const NodeEntry(EntityId.FIELD_RAT),
        t0,
      );
      nodes.poolFor(zone, EntityId.FIELD_RAT)!.count = 6;
      zone.pickedTarget = 'node:SOUTHGLEN_FIELDSTONE_QUARRY';

      final back = Zone.fromJson(zone.toJson());
      final cellar = back.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR]!;
      // the first rat entry twice, the cellar's other two rats once each
      expect(cellar.discoveriesAt(const NodeEntry(EntityId.FIELD_RAT)), 2);
      expect(cellar.discoveriesAt(const NodeEntry(EntityId.FIELD_RAT, 3)), 1);
      expect(cellar.discoveriesOf(EntityId.COPPER), 1);
      expect(back.regenClocks[EntityId.FIELD_RAT], t0);
      expect(nodes.poolFor(back, EntityId.FIELD_RAT)!.count, 6);
      expect(back.pickedTarget, 'node:SOUTHGLEN_FIELDSTONE_QUARRY');
    });

    test('an old save\'s explorations become discoveries, round-robin', () {
      // the old explorations walked a node's entities in authored order,
      // one each: what landed on each entity is its discoveries now
      const orchard = NodeId.SOUTHGLEN_ORCHARD;
      final fed = NodeService.entitiesOf(orchard);
      expect(fed, hasLength(3));
      final state = NodeState.tryFromJson({
        'found': true,
        'damage': 3,
        'surveys': 5,
      }, node: orchard)!;
      expect(state.discoveriesOf(fed[0]), 2);
      expect(state.discoveriesOf(fed[1]), 2);
      expect(state.discoveriesOf(fed[2]), 1);
      // found with no explorations revealed nothing
      final bare = NodeState.tryFromJson({'found': true}, node: orchard)!;
      expect(bare.total, 0);
    });

    test('a retired Southglen node hands its discoveries to its successor', () {
      final zone = Zone.fromJson({
        'id': 'TUTORIAL_FARM',
        'name': 'Southglen Meadow',
        'permanentEntities': <dynamic>[],
        'discoveredEntities': <dynamic>[],
        'pickedTarget': 'node:SOUTHGLEN_HAYRICK',
        'nodes': {
          'SOUTHGLEN_GRAIN_LOFT': {'found': true, 'damage': 0, 'surveys': 2},
          'SOUTHGLEN_ROOT_CELLAR': {'damage': 4, 'surveys': 1},
          'SOUTHGLEN_WINDBREAK_ROW': {'damage': 9},
        },
      });
      final successor = NodeId.retiredSuccessor['SOUTHGLEN_GRAIN_LOFT'];
      expect(successor, NodeId.SOUTHGLEN_ROOT_CELLAR);
      final cellar = zone.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR]!;
      // the cellar's own exploration, and the loft's two, walked over the
      // cellar's table, each walked from its start: rat, then rat and
      // copper
      expect(cellar.discoveriesOf(EntityId.FIELD_RAT), 2);
      expect(cellar.discoveriesOf(EntityId.COPPER), 1);
      // an unexplored retired node passes on nothing
      expect(zone.nodes[NodeId.SOUTHGLEN_HEDGEROW]?.total ?? 0, 0);
      expect(zone.pickedTarget, 'node:SOUTHGLEN_ROOT_CELLAR');
      expect(NodeId.inZone(ZoneId.TUTORIAL_FARM), hasLength(7));
    });

    test('a save from before nodes keeps what it had explored', () {
      final zone = Zone.fromJson({
        'id': 'TUTORIAL_FARM',
        'name': 'Southglen Meadow',
        'permanentEntities': <dynamic>[],
        'discoveredEntities': [
          {'id': 'FIELD_RAT', 'count': 37},
          {'id': 'COW', 'count': 0},
        ],
      });
      final cellar = zone.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR]!;
      expect(cellar.isDiscovered(EntityId.FIELD_RAT), isTrue);
      expect(nodes.poolFor(zone, EntityId.FIELD_RAT)!.count, 37);
      expect(
        zone.nodes[NodeId.SOUTHGLEN_NORTH_PASTURE]!.isDiscovered(EntityId.COW),
        isTrue,
      );
      expect(zone.nodes[NodeId.SOUTHGLEN_FIELDSTONE_QUARRY], isNull);

      // what stood stays on the pool
      nodes.settle(zone, t0);
      expect(nodes.poolFor(zone, EntityId.FIELD_RAT)!.count, 37);
    });

    test('an old save\'s waiting paths are opened as it loads', () {
      final factory = GameSessionFactory();
      final catalogs = factory.catalog1();
      final save = factory.newGame(catalogs);
      final road = ZoneTravelGraph.neighbours(ZoneId.TUTORIAL_FARM).first;
      save.worldData.zones[ZoneId.TUTORIAL_FARM]!.pendingPaths.add(road);
      final session = factory.create(
        save: save,
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
      expect(
        session.saveGameData.worldData.isRoadKnown(ZoneId.TUTORIAL_FARM, road),
        isTrue,
      );
      expect(
        session
            .saveGameData
            .worldData
            .zones[ZoneId.TUTORIAL_FARM]!
            .pendingPaths,
        isEmpty,
      );
      session.dispose();
    });
  });
}
