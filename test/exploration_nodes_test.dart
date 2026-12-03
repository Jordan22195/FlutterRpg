import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/encounter_data.dart';
import 'package:rpg/data/explore_target.dart';
import 'package:rpg/data/node_view.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/encounter_service.dart';
import 'package:rpg/services/node_service.dart';
import 'package:rpg/services/path_discovery_service.dart';

/// design/EXPLORATION_NODES.md: zones are named nodes, each a set of regen
/// rates; a zone's farm pools grow at the total rate of its found nodes, up
/// to a day's growth; exploring is a fight against the nodes, weakest
/// first; and once nothing is worth attacking, exploring stocks the zone.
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

  void setExplorationLevel(GameSession session, int level) {
    final skill =
        session.saveGameData.playerData.skillData[SkillId.EXPLORATION]!;
    skill.xp = skill.xpTable[level];
  }

  WorldData freshWorld() {
    final factory = GameSessionFactory();
    return factory.newGame(factory.catalog1()).worldData;
  }

  /// How far every pool [zone]'s found nodes feed stands over its cap,
  /// summed.
  int overCap(Zone zone) => nodes
      .fedEntities(zone)
      .fold<int>(
        0,
        (s, e) => s + nodes.poolFor(zone, e)!.count - nodes.capOfType(zone, e),
      );

  /// Finds [node] in [zone], as a defeat would: its first exploration,
  /// which reveals the first entity it feeds.
  void findOnly(Zone zone, WorldData world, NodeId node) {
    final target = nodes
        .targets(zone, world, 999)
        .firstWhere((t) => t.node == node);
    final event = nodes.applyDamage(zone, world, target, target.maxHp, t0);
    expect(event, isNotNull);
  }

  /// Finds [node] in [zone] and explores it through its first bar, so
  /// every entity it feeds stands revealed (at node level 2).
  void find(Zone zone, WorldData world, NodeId node) {
    findOnly(zone, world, node);
    for (var i = 1; i < NodeService.explorationsToFill(node); i++) {
      final t = nodes.nodeTarget(zone, node);
      if (t == null) return; // a dungeon entrance is only ever found
      nodes.applyDamage(zone, world, t, t.maxHp, t0, rng: Random(i));
    }
  }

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

    test('every node has positive hitpoints and a rate for each entity', () {
      for (final n in NodeId.values) {
        expect(nodes.discoveryHp(n), greaterThan(0), reason: n.name);
        if (NodeService.isDungeon(n)) continue;
        for (final e in n.definition.entities) {
          expect(nodes.baseRateOf(n, e), greaterThan(0), reason: n.name);
        }
      }
    });

    test('a zone has one node per entity, each feeding 2 to 5', () {
      const devZones = {ZoneId.DEV_FOREST, ZoneId.DEV_DUNGEON_TESTING};
      for (final zone in ZoneId.values) {
        if (devZones.contains(zone)) continue;
        final farm = [
          for (final n in NodeId.inZone(zone))
            if (!NodeService.isDungeon(n)) n,
        ];
        if (farm.isEmpty) continue;
        final heads = farm.map((n) => n.definition.entity).toList();
        expect(heads.toSet().length, heads.length, reason: zone.name);
        for (final n in farm) {
          expect(
            n.definition.entities.toSet().length,
            inInclusiveRange(2, 5),
            reason: n.name,
          );
          // everything a node feeds is some node's headline in the zone,
          // but for Southglen, kept to six nodes for seven entities: its
          // tree rides on the Hedgerow and the Orchard
          if (zone == ZoneId.TUTORIAL_FARM) continue;
          expect(heads, containsAll(n.definition.entities), reason: n.name);
        }
      }
    });

    test('a cow field is harder to find than a rat cellar', () {
      expect(
        nodes.discoveryHp(NodeId.SOUTHGLEN_NORTH_PASTURE),
        greaterThan(nodes.discoveryHp(NodeId.SOUTHGLEN_ROOT_CELLAR)),
      );
      expect(
        nodes.discoveryHp(NodeId.SOUTHGLEN_SCARECROW_FIELD),
        greaterThan(nodes.discoveryHp(NodeId.SOUTHGLEN_NORTH_PASTURE)),
      );
    });
  });

  group('targeting', () {
    test('the first node of the starting zone falls inside a minute', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      final weakestNode = nodes
          .ordered(nodes.targets(zone, world, 1), attack: 1, weaponDamage: 2)
          .firstWhere((t) => t.node != null);
      final explores = nodes.exploresLeft(
        weakestNode,
        attack: 1,
        weaponDamage: 2,
      );
      // 3s explores: a minute is 20 of them
      expect(explores, lessThanOrEqualTo(25));
    });

    test('weakest first, ties by catalog', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      final order = nodes.ordered(
        nodes.targets(zone, world, 10),
        attack: 10,
        weaponDamage: 2,
      );
      final firstNode = order.indexWhere((t) => t.node != null);
      expect(order.take(firstNode).every((t) => t.priority), isTrue);
      final nodeTargets = order.skip(firstNode).toList();
      for (var i = 1; i < nodeTargets.length; i++) {
        expect(
          nodes.exploresLeft(nodeTargets[i], attack: 10, weaponDamage: 2),
          greaterThanOrEqualTo(
            nodes.exploresLeft(nodeTargets[i - 1], attack: 10, weaponDamage: 2),
          ),
        );
      }
      // nodes that cost the same come in catalog order
      final catalog = NodeId.inZone(ZoneId.TUTORIAL_FARM);
      for (var i = 1; i < nodeTargets.length; i++) {
        final a = nodeTargets[i - 1], b = nodeTargets[i];
        if (nodes.exploresLeft(a, attack: 10, weaponDamage: 2) !=
            nodes.exploresLeft(b, attack: 10, weaponDamage: 2)) {
          continue;
        }
        expect(catalog.indexOf(a.node!), lessThan(catalog.indexOf(b.node!)));
      }
    });

    test('a node whose entity opens above you is not a target', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      final at1 = nodes.targets(zone, world, 1).map((t) => t.node).toSet();
      expect(at1, isNot(contains(NodeId.SOUTHGLEN_NORTH_PASTURE)));
      expect(
        nodes.lockedNodes(zone, 1).map((l) => l.node),
        contains(NodeId.SOUTHGLEN_NORTH_PASTURE),
      );
    });

    test('a target you can barely hit is passed over', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.MOLTENSPIRE_PEAKS]!;
      final all = nodes.targets(zone, world, 999);
      expect(all, isNotEmpty);
      expect(nodes.ordered(all, attack: 1, weaponDamage: 2), isEmpty);
      expect(nodes.anyStalled(all, attack: 1, weaponDamage: 2), isTrue);
    });

    test('a picked node stays picked when found, now to stock it', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      final hayrick = nodes
          .targets(zone, world, 1)
          .firstWhere((t) => t.node == NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      zone.pickedTarget = hayrick.key;
      final current = nodes.currentTarget(
        zone,
        world,
        level: 1,
        attack: 1,
        weaponDamage: 2,
      );
      expect(current?.node, NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      nodes.applyDamage(zone, world, current!, current.maxHp, t0);
      expect(zone.pickedTarget, hayrick.key);
      final next = nodes.currentTarget(
        zone,
        world,
        level: 1,
        attack: 1,
        weaponDamage: 2,
      );
      expect(next?.kind, ExploreTargetKind.explore);
      expect(next?.node, NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
    });

    test(
      'a dungeon entrance waits until every other node is fully explored',
      () {
        final world = freshWorld();
        final forest = world.zones[ZoneId.SOUTHWOOD_FOREST]!;
        const camp = NodeId.SOUTHWOOD_GOBLIN_CAMP;
        final others = [
          for (final n in NodeId.inZone(forest.id))
            if (!NodeService.isDungeon(n)) n,
        ];
        expect(others, isNotEmpty);
        for (final n in others) {
          expect(NodeService.awaitsOtherNodes(forest, camp), isTrue);
          expect(
            nodes.targets(forest, world, 999).map((t) => t.node),
            isNot(contains(camp)),
          );
          find(forest, world, n);
        }
        expect(NodeService.awaitsOtherNodes(forest, camp), isFalse);
        expect(
          nodes.targets(forest, world, 999).map((t) => t.node),
          contains(camp),
        );
      },
    );

    test(
      'a permanent dungeon entrance stands once every node is fully explored',
      () {
        final session = buildSession();
        final world = session.saveGameData.worldData;
        final coast = world.zones[ZoneId.SALTWIND_COAST]!;
        bool brinedeepStands() => session.worldController
            .zoneEntities(ZoneId.SALTWIND_COAST)
            .any((e) => e.id == EntityId.BRINEDEEP_CAVES_ENTRANCE);
        expect(
          coast.permanentEntities.map((e) => e.id),
          contains(EntityId.BRINEDEEP_CAVES_ENTRANCE),
        );
        final farm = NodeId.inZone(coast.id);
        expect(farm, isNotEmpty);
        // finding every node is not enough: each needs its full exploration
        for (final n in farm) {
          findOnly(coast, world, n);
        }
        expect(brinedeepStands(), isFalse);
        for (final n in farm) {
          expect(brinedeepStands(), isFalse, reason: 'before ${n.name}');
          for (var i = 1; i < NodeService.explorationsToFill(n); i++) {
            final t = nodes.nodeTarget(coast, n)!;
            nodes.applyDamage(coast, world, t, t.maxHp, t0, rng: Random(i));
          }
        }
        expect(brinedeepStands(), isTrue);
      },
    );

    test('a picked dungeon entrance clears when found', () {
      final world = freshWorld();
      final forest = world.zones[ZoneId.SOUTHWOOD_FOREST]!;
      const camp = NodeId.SOUTHWOOD_GOBLIN_CAMP;
      for (final n in NodeId.inZone(forest.id)) {
        if (!NodeService.isDungeon(n)) find(forest, world, n);
      }
      final target = nodes
          .targets(forest, world, 999)
          .firstWhere((t) => t.node == camp);
      forest.pickedTarget = target.key;
      nodes.applyDamage(forest, world, target, target.maxHp, t0);
      expect(forest.nodes[camp]!.discovered, isTrue);
      expect(forest.pickedTarget, isNull);
    });
  });

  group('discovery', () {
    test('the explores to fell a node match live swings, overkill wasted', () {
      // what an offline batch charges a node: live swings, a hit that fells
      // it capped at what it had left, so the spare is lost
      final encounters = EncounterService();
      for (final (hp, defence, attack) in [
        (2, 1, 1),
        (5, 1, 10),
        (11, 5, 5),
        (40, 20, 30),
      ]) {
        final target = ExploreTarget(
          kind: ExploreTargetKind.discover,
          node: NodeId.SOUTHGLEN_ROOT_CELLAR,
          maxHp: hp,
          damage: 0,
          defence: defence,
        );
        final charged = nodes.exploresToFell(
          target,
          attack: attack,
          weaponDamage: 1,
        );
        expect(
          charged,
          greaterThanOrEqualTo(
            nodes.exploresLeft(target, attack: attack, weaponDamage: 1) - 1e-9,
          ),
        );
        final rng = Random(7);
        const trials = 20000;
        var swings = 0;
        for (var i = 0; i < trials; i++) {
          var left = hp;
          while (left > 0) {
            left -= encounters.calculateAttackDamage(
              attackerAttack: attack,
              defenderDefense: defence,
              defenderHp: left,
              weaponDamage: 1,
              rng: rng,
            );
            swings++;
          }
        }
        expect(
          swings / trials,
          closeTo(charged, charged * 0.03),
          reason: 'hp $hp, def $defence, atk $attack',
        );
      }
    });

    test(
      'finding a node reveals its first entity, and stands an hour of it',
      () {
        final world = freshWorld();
        final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
        const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
        expect(nodes.typeRegenPerMinute(zone, EntityId.FIELD_RAT), 0);
        final fed = nodes.fedBy(loft).toList();
        expect(fed.length, greaterThan(1));
        // the first exploration finds the node and reveals its first entity,
        // standing an hour of its rate; the rest wait on its progress bar
        final target = nodes
            .targets(zone, world, 999)
            .firstWhere((t) => t.node == loft);
        final event = nodes.applyDamage(zone, world, target, target.maxHp, t0);
        expect(event?.kind, ExploreTargetKind.discover);
        expect(zone.nodes[loft]!.discovered, isTrue);
        expect(zone.nodes[loft]!.explorations, 1);
        expect(event?.unlocked, [fed.first]);
        for (final e in fed.skip(1)) {
          expect(nodes.poolFor(zone, e), isNull, reason: e.name);
        }
        expect(
          nodes.poolFor(zone, fed.first)!.count,
          nodes.foundGrant(loft, fed.first),
        );
        expect(
          nodes.typeRegenPerMinute(zone, fed.first),
          nodes.rateOf(loft, fed.first, state: zone.nodes[loft]),
        );
        expect(world.seenEntities, contains(fed.first));
      },
    );

    test('a second node of the same type adds its rate to the same pool', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
      final one = nodes.typeRegenPerMinute(zone, EntityId.FIELD_RAT);
      find(zone, world, NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      final both =
          one +
          nodes.rateOf(
            NodeId.SOUTHGLEN_FIELDSTONE_QUARRY,
            EntityId.FIELD_RAT,
            state: zone.nodes[NodeId.SOUTHGLEN_FIELDSTONE_QUARRY],
          );
      expect(
        nodes.typeRegenPerMinute(zone, EntityId.FIELD_RAT),
        closeTo(both, 1e-9),
      );
      expect(
        nodes.capOfType(zone, EntityId.FIELD_RAT),
        (both * 60 * 24).floor(),
      );
      expect(
        zone.discoveredEntities.where((e) => e.id == EntityId.FIELD_RAT),
        hasLength(1),
      );
    });

    test('nodes have no tiers: a found node has no target left', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
      find(zone, world, loft);
      expect(zone.nodes[loft]!.discovered, isTrue);
      expect(
        nodes.targets(zone, world, 999).where((t) => t.node == loft),
        isEmpty,
      );
    });

    test('damage toward a target is kept when another is picked', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      final loft = nodes
          .targets(zone, world, 1)
          .firstWhere((t) => t.node == NodeId.SOUTHGLEN_ROOT_CELLAR);
      // short of felling it, so it still stands as a target
      expect(loft.maxHp, greaterThan(1));
      final dealt = loft.maxHp - 1;
      nodes.applyDamage(zone, world, loft, dealt, t0);
      final again = nodes
          .targets(zone, world, 1)
          .firstWhere((t) => t.node == NodeId.SOUTHGLEN_ROOT_CELLAR);
      expect(again.damage, dealt);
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

    test('a pool stops at a day of its rate', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT)!;
      final rate = nodes.typeRegenPerMinute(zone, EntityId.FIELD_RAT);
      final cap = nodes.capOfType(zone, EntityId.FIELD_RAT);
      expect(cap, (rate * 60 * 24).floor());
      nodes.settle(zone, t0.add(const Duration(hours: 22)));
      expect(pool.count, lessThan(cap));
      nodes.settle(zone, t0.add(const Duration(hours: 48)));
      expect(pool.count, cap);
      expect(nodes.nextRegenOfType(zone, EntityId.FIELD_RAT), isNull);
    });

    test('an upgrade grows only its own rate, by its rarity', () {
      // rate upgrades are off for now: the progress bar replaced them
      NodeService.rateUpgradesEnabled = true;
      addTearDown(() => NodeService.rateUpgradesEnabled = false);
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
      find(zone, world, loft);
      final state = zone.nodes[loft]!;
      final rat = nodes.rateOf(loft, EntityId.FIELD_RAT, state: state);
      final hen = nodes.rateOf(loft, EntityId.CHICKEN, state: state);
      // an upgrade adds a share of the base, on top of the node's levels
      final base = nodes.baseRateOf(loft, EntityId.FIELD_RAT);
      nodes.applyUpgrade(
        state,
        const RateUpgrade(
          entity: EntityId.FIELD_RAT,
          rarity: Rarity.RARE,
          bonus: 0.10,
        ),
      );
      expect(
        nodes.rateOf(loft, EntityId.FIELD_RAT, state: state),
        closeTo(rat + base * 0.10, 1e-9),
      );
      expect(nodes.rateOf(loft, EntityId.CHICKEN, state: state), hen);
      expect(nodes.rarityOf(zone, loft, EntityId.FIELD_RAT), Rarity.RARE);
      expect(nodes.rarityOf(zone, loft, EntityId.CHICKEN), Rarity.COMMON);

      // a lesser one still stacks, and the rate keeps its best rarity
      nodes.applyUpgrade(
        state,
        const RateUpgrade(
          entity: EntityId.FIELD_RAT,
          rarity: Rarity.COMMON,
          bonus: 0.02,
        ),
      );
      expect(
        nodes.rateOf(loft, EntityId.FIELD_RAT, state: state),
        closeTo(rat + base * 0.12, 1e-9),
      );
      expect(nodes.rarityOf(zone, loft, EntityId.FIELD_RAT), Rarity.RARE);
      expect(
        nodes.typeRegenPerMinute(zone, EntityId.FIELD_RAT),
        closeTo(rat + base * 0.12, 1e-9),
      );
    });

    test('upgrade rolls follow their odds, on the node\'s own rates', () {
      final rng = Random(5);
      const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
      const rolls = 200000;
      final rolled = [
        for (var i = 0; i < rolls; i++) nodes.rollUpgrade(loft, rng),
      ].whereType<RateUpgrade>().toList();
      expect(rolled.length / rolls, closeTo(NodeService.upgradeChance, 0.005));
      final total = NodeService.upgradeOdds.values.fold<double>(
        0,
        (s, w) => s + w,
      );
      for (final MapEntry(:key, :value) in NodeService.upgradeOdds.entries) {
        final share = rolled.where((u) => u.rarity == key).length;
        expect(share / rolled.length, closeTo(value / total, 0.01));
      }
      expect(
        rolled.map((u) => u.entity).toSet(),
        loft.definition.entities.toSet(),
      );
      for (final u in rolled) {
        expect(u.bonus, NodeService.upgradeBonus[u.rarity]);
      }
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

  group('the explore action', () {
    test('a live explore swings at the current target and pays xp', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      final before =
          session.saveGameData.playerData.skillData[SkillId.EXPLORATION]!.xp;
      session.worldController.doExplore(1);
      final result = session.worldController.lastExploreResult!;
      expect(result.actionsPerformed, 1);
      expect(result.target, isNotNull);
      expect(
        session.saveGameData.playerData.skillData[SkillId.EXPLORATION]!.xp,
        greaterThan(before),
      );
      if (result.damage > 0 && result.events.isEmpty) {
        final key = result.target!.key;
        final dealt = result.target!.kind == ExploreTargetKind.path
            ? zone.pathDamage[result.target!.path]
            : zone.nodes[result.target!.node]?.damage;
        expect(dealt, result.damage, reason: key);
      }
      session.dispose();
    });

    test('an offline batch finds the zone, then explores it further', () {
      final session = buildSession();
      setExplorationLevel(session, 20);
      final world = session.saveGameData.worldData;
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      final result = session.explorationSystem.explore(
        playerState: session.saveGameData.playerData,
        worldState: world,
        playerInventory: session.saveGameData.inventoryData,
        numTimesToExplore: 50000,
        offline: true,
      );
      for (final n in NodeId.inZone(ZoneId.TUTORIAL_FARM)) {
        expect(zone.nodes[n]?.discovered, isTrue, reason: n.name);
      }
      expect(
        result.events.where((e) => e.kind == ExploreTargetKind.explore),
        isNotEmpty,
      );
      // an exploration always pays a drop off what the node feeds
      expect(result.items, isNotEmpty);
      session.dispose();
    });

    test('a batch spends what the same explores would, live', () {
      // the batch settles off the mean: over many explores its damage
      // lands where live swings' does, within the variance of the rolls
      final live = buildSession();
      final batch = buildSession();
      for (final s in [live, batch]) {
        setExplorationLevel(s, 5);
      }
      for (var i = 0; i < 400; i++) {
        live.worldController.doExplore(1);
      }
      batch.worldController.doExplore(400, offline: true);
      int found(GameSession s) => s
          .saveGameData
          .worldData
          .zones[ZoneId.TUTORIAL_FARM]!
          .nodes
          .values
          .where((n) => n.discovered)
          .length;
      expect((found(live) - found(batch)).abs(), lessThanOrEqualTo(2));
      live.dispose();
      batch.dispose();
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
        // trees are the orchard's second find: its full bar unlocks them
        zone.nodes[NodeId.SOUTHGLEN_ORCHARD]!.explorations =
            NodeService.explorationsToFill(NodeId.SOUTHGLEN_ORCHARD);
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

  group('the progress bar', () {
    /// Explores [node] once, as an explore that fells it would: the first
    /// time finds it.
    NodeEvent? exploreOnce(Zone zone, NodeId node, DateTime now) {
      final world = freshWorld();
      final target =
          nodes.nodeTarget(zone, node) ??
          nodes.targets(zone, world, 999).firstWhere((t) => t.node == node);
      return nodes.applyDamage(
        zone,
        world,
        target,
        target.maxHp,
        now,
        rng: Random(1),
      );
    }

    test('explorations roll no rate upgrades while they are off', () {
      expect(NodeService.rateUpgradesEnabled, isFalse);
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
      find(zone, world, cellar);
      for (var i = 0; i < 40; i++) {
        expect(exploreOnce(zone, cellar, t0)?.upgrade, isNull);
      }
      expect(zone.nodes[cellar]!.upgrades, isEmpty);
    });

    test('a saved upgrade no longer counts toward a rate', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
      find(zone, world, cellar);
      final state = zone.nodes[cellar]!;
      final base = nodes.rateOf(cellar, EntityId.FIELD_RAT, state: state);
      nodes.applyUpgrade(
        state,
        const RateUpgrade(
          entity: EntityId.FIELD_RAT,
          rarity: Rarity.EPIC,
          bonus: 0.25,
        ),
      );
      expect(nodes.rateOf(cellar, EntityId.FIELD_RAT, state: state), base);
      expect(nodes.rarityOf(zone, cellar, EntityId.FIELD_RAT), Rarity.COMMON);
    });

    test('the bar unlocks its entities evenly, the last on completion', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
      final fed = nodes.fedBy(cellar).toList();
      expect(fed.length, greaterThan(1));
      for (final e in fed) {
        expect(nodes.foundNodesOf(zone, e), isEmpty);
      }

      // one exploration per entity fills the bar, the find the first
      expect(NodeService.explorationsToFill(cellar), fed.length);
      final unlockedAt = <EntityId, int>{};
      for (var i = 1; i <= fed.length; i++) {
        final event = exploreOnce(zone, cellar, t0);
        for (final e in event!.unlocked) {
          unlockedAt[e] = i;
          // an unlock stands an hour of its rate at once
          expect(
            nodes.poolFor(zone, e)!.count,
            greaterThanOrEqualTo(nodes.foundGrant(cellar, e)),
          );
        }
      }
      // one entity an exploration, in authored order: the first on the
      // find, the last on the full bar
      for (final (i, e) in fed.indexed) {
        expect(unlockedAt[e], i + 1, reason: e.name);
      }
      expect(nodes.unlockedBy(cellar, state: zone.nodes[cellar]), fed);
    });

    test('five entities unlock at 20, 40, 60, 80 and 100%', () {
      // the split itself, off a node's authored order
      final five = NodeId.values.firstWhere(
        (n) => nodes.fedBy(n).length == 5,
        orElse: () => NodeId.SOUTHGLEN_ROOT_CELLAR,
      );
      final fed = nodes.fedBy(five).toList();
      if (fed.length != 5) return; // no five-entity node authored
      expect(
        [for (final e in fed) nodes.unlockAt(five, e)],
        [0.2, 0.4, 0.6, 0.8, 1.0],
      );
    });

    test('a full bar levels the node up, over and over, with no cap', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
      final fed = nodes.fedBy(cellar).toList();
      final n = NodeService.explorationsToFill(cellar);
      final hp = nodes.discoveryHp(cellar);
      final def = nodes.defenceOf(cellar);
      NodeState? state() => zone.nodes[cellar];
      expect(NodeService.levelOf(cellar, state()), 1);

      for (var level = 1; level <= 4; level++) {
        for (var i = 0; i < n; i++) {
          final before = {
            for (final e in fed) e: nodes.rateOf(cellar, e, state: state()),
          };
          final event = exploreOnce(zone, cellar, t0)!;
          expect(event.levelUp, i == n - 1);
          // an exploration raises one entity's rate, the next in order, by
          // 10% of its base (from 0 to base + 10% the bar that reveals it)
          for (final (k, e) in fed.indexed) {
            final after = nodes.rateOf(cellar, e, state: state());
            final base = nodes.baseRateOf(cellar, e);
            if (k == i) {
              expect(
                after,
                closeTo(base * (1 + NodeService.levelRateStep * level), 1e-9),
                reason: e.name,
              );
            } else {
              expect(after, before[e], reason: e.name);
            }
          }
        }
        expect(NodeService.levelOf(cellar, state()), level + 1);
        expect(NodeService.progressOf(cellar, state()), 0);
        // each level is one harder
        expect(nodes.defenceOf(cellar, state: state()), def + level);
      }
      expect(nodes.exploreHp(cellar, state: state()), greaterThan(hp));
      expect(
        nodes.typeRegenPerMinute(zone, fed.first),
        closeTo(nodes.baseRateOf(cellar, fed.first) * 1.4, 1e-9),
      );
    });

    test('a node shows an entity only once its own bar unlocks it', () {
      final session = buildSession();
      final world = session.worldController;
      final save = session.saveGameData.worldData;
      final zone = save.zones[ZoneId.TUTORIAL_FARM]!;
      const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
      const quarry = NodeId.SOUTHGLEN_FIELDSTONE_QUARRY;
      // rats seen, unlocked on the cellar
      find(zone, save, cellar);
      expect(save.seenEntities, contains(EntityId.FIELD_RAT));
      bool known(NodeId n) => world
          .nodeViews(ZoneId.TUTORIAL_FARM)
          .firstWhere((v) => v.node == n)
          .rates
          .firstWhere((r) => r.entity == EntityId.FIELD_RAT)
          .known;
      bool screenKnown(NodeId n) => world
          .nodeRates(ZoneId.TUTORIAL_FARM, n)
          .firstWhere((r) => r.entity == EntityId.FIELD_RAT)
          .known;
      expect(known(cellar), isTrue);
      expect(screenKnown(cellar), isTrue);
      // the quarry still to find shows them as a "?", seen or not
      expect(known(quarry), isFalse);
      expect(screenKnown(quarry), isFalse);
      // still a "?" until the quarry's own bar reveals them
      while (!nodes.isUnlocked(
        quarry,
        EntityId.FIELD_RAT,
        state: zone.nodes[quarry],
      )) {
        final t =
            nodes.nodeTarget(zone, quarry) ??
            nodes.targets(zone, save, 999).firstWhere((t) => t.node == quarry);
        nodes.applyDamage(zone, save, t, t.maxHp, t0);
      }
      expect(known(quarry), isTrue);
      expect(screenKnown(quarry), isTrue);
      session.dispose();
    });

    test("a found node's view carries its progress", () {
      final session = buildSession();
      final world = session.worldController;
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
      find(zone, session.saveGameData.worldData, cellar);
      final n = NodeService.explorationsToFill(cellar);
      zone.nodes[cellar]!.explorations = 2 * n + 1;
      NodeView view(NodeId n) =>
          world.nodeViews(ZoneId.TUTORIAL_FARM).firstWhere((v) => v.node == n);
      expect(view(cellar).progress, closeTo(1 / n, 1e-9));
      expect(view(cellar).nodeLevel, 3);
      expect(world.nodeLevelOf(ZoneId.TUTORIAL_FARM, cellar), 3);
      expect(view(NodeId.SOUTHGLEN_HEDGEROW).progress, isNull);
      session.dispose();
    });
  });

  group('exploring a node', () {
    test(
      'an exploration falls at the node\'s own hitpoints within a level',
      () {
        final world = freshWorld();
        final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
        const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
        ExploreTarget first() =>
            nodes.targets(zone, world, 999).firstWhere((t) => t.node == loft);
        final target = first();
        expect(target.kind, ExploreTargetKind.discover);
        expect(target.maxHp, nodes.discoveryHp(loft));
        expect(
          nodes.applyDamage(zone, world, target, target.maxHp - 1, t0),
          isNull,
        );
        final again = first();
        expect(again.remaining, 1);
        final event = nodes.applyDamage(zone, world, again, 1, t0);
        expect(event?.kind, ExploreTargetKind.discover);
        expect(event?.node, loft);
        expect(event?.unlocked, [nodes.fedBy(loft).first]);
        expect(zone.nodes[loft]!.explorations, 1);
        for (var i = 1; i < NodeService.explorationsToFill(loft); i++) {
          final t = nodes.nodeTarget(zone, loft)!;
          expect(t.kind, ExploreTargetKind.explore);
          expect(t.maxHp, target.maxHp);
          nodes.applyDamage(zone, world, t, t.maxHp, t0, rng: Random(i));
        }
        expect(
          zone.nodes[loft]!.explorations,
          NodeService.explorationsToFill(loft),
        );
        // the next level is harder
        expect(
          nodes.nodeTarget(zone, loft)!.maxHp,
          greaterThanOrEqualTo(target.maxHp),
        );
      },
    );

    test(
      'once nothing is left to find, the zone explores its fastest found node',
      () {
        final world = freshWorld();
        final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
        for (final n in NodeId.inZone(ZoneId.TUTORIAL_FARM)) {
          find(zone, world, n);
        }
        for (final to in ZoneTravelGraph.neighbours(ZoneId.TUTORIAL_FARM)) {
          world.discoverRoad(ZoneId.TUTORIAL_FARM, to);
        }
        final next = nodes.currentTarget(
          zone,
          world,
          level: 10,
          attack: 10,
          weaponDamage: 2,
        );
        expect(next?.kind, ExploreTargetKind.explore);
        final fastest = nodes
            .nodeTargets(zone)
            .map((t) => nodes.exploresLeft(t, attack: 10, weaponDamage: 2))
            .reduce(min);
        expect(nodes.exploresLeft(next!, attack: 10, weaponDamage: 2), fastest);
      },
    );

    test('an exploration pays what the node\'s entities drop', () {
      final session = buildSession();
      final world = session.saveGameData.worldData;
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
      find(zone, world, loft);
      session.worldController.exploreNode(loft);
      final result = session.explorationSystem.explore(
        playerState: session.saveGameData.playerData,
        worldState: world,
        playerInventory: session.saveGameData.inventoryData,
        numTimesToExplore: 3000,
        offline: true,
        rng: Random(11),
      );
      final explored = result.events
          .where((e) => e.kind == ExploreTargetKind.explore)
          .length;
      // each level is one harder, so explorations slow as the node climbs
      expect(explored, greaterThan(10));
      final allowed = <ItemId>{
        for (final e in loft.definition.entities)
          for (final d
              in (e.definition as EncounterEntityDefinition).weightedDropTable)
            d.id.id,
        ?ScoutingMaps.mapOf(ZoneId.TUTORIAL_FARM, Rarity.COMMON),
      };
      expect(result.items, isNotEmpty);
      for (final stack in result.items) {
        expect(allowed, contains(stack.id), reason: stack.id.name);
      }
      session.dispose();
    });

    test('a harder node turns up a deeper cache', () {
      final system = buildSession().explorationSystem;
      final easy = system.cacheFor(NodeId.SOUTHGLEN_ROOT_CELLAR)!;
      final hard = NodeId.values.firstWhere(
        (n) => !NodeService.isDungeon(n) && nodes.nodeLevel(n) >= 40,
      );
      final deep = system.cacheFor(hard)!;
      final tier = (EntityId id) =>
          (id.definition as HiddenCacheEntityDefinition).tier.index;
      expect(tier(deep), greaterThan(tier(easy)));
    });

    test('a rumour or a dungeon entrance has nothing to explore again', () {
      final world = freshWorld();
      final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
      expect(nodes.nodeTarget(zone, NodeId.SOUTHGLEN_ROOT_CELLAR), isNull);
      const dungeon = NodeId.SOUTHWOOD_GOBLIN_CAMP;
      expect(NodeService.isDungeon(dungeon), isTrue);
      final forest = world.zones[ZoneId.SOUTHWOOD_FOREST]!;
      for (final n in NodeId.inZone(forest.id)) {
        if (!NodeService.isDungeon(n)) find(forest, world, n);
      }
      find(forest, world, dungeon);
      expect(nodes.nodeTarget(forest, dungeon), isNull);
    });

    test('a picked found node keeps every explore, live and offline', () {
      final session = buildSession();
      final world = session.worldController;
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      const loft = NodeId.SOUTHGLEN_ROOT_CELLAR;
      find(zone, session.saveGameData.worldData, loft);
      final state = zone.nodes[loft]!;
      world.exploreNode(loft);
      expect(zone.pickedTarget, 'node:${loft.name}');
      expect(world.exploreTarget(zone.id)?.kind, ExploreTargetKind.explore);

      world.doExplore(1000, offline: true);
      // nothing else in the zone was found: the pick held the whole batch
      expect(
        NodeId.inZone(
          ZoneId.TUTORIAL_FARM,
        ).where((n) => zone.nodes[n]?.discovered ?? false),
        [loft],
      );
      expect(state.explorations, greaterThan(0));
      expect(zone.pickedTarget, 'node:${loft.name}');

      final before = state.explorations;
      for (var i = 0; i < 200; i++) {
        world.doExplore(1);
      }
      expect(state.explorations, greaterThan(before));
      expect(zone.pickedTarget, 'node:${loft.name}');
      session.dispose();
    });
  });

  group('picking a target', () {
    test('a node picked on its encounter is explored on once found', () {
      final session = buildSession();
      final world = session.worldController;
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      world.exploreNode(NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      expect(zone.pickedTarget, 'node:SOUTHGLEN_FIELDSTONE_QUARRY');
      expect(world.isExploringZoneViewed(), isFalse);
      // enough to find it
      world.doExplore(5000, offline: true);
      expect(
        zone.nodes[NodeId.SOUTHGLEN_FIELDSTONE_QUARRY]?.discovered,
        isTrue,
      );
      expect(zone.pickedTarget, 'node:SOUTHGLEN_FIELDSTONE_QUARRY');
      // the rest of the batch went on it, not on another node
      expect(
        NodeId.inZone(
          ZoneId.TUTORIAL_FARM,
        ).where((n) => zone.nodes[n]?.discovered ?? false),
        [NodeId.SOUTHGLEN_FIELDSTONE_QUARRY],
      );
      expect(
        zone.nodes[NodeId.SOUTHGLEN_FIELDSTONE_QUARRY]!.explorations,
        greaterThan(0),
      );
      session.dispose();
    });

    test("the zone's Explore drops a picked target", () {
      final session = buildSession();
      final world = session.worldController;
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      world.exploreNode(NodeId.SOUTHGLEN_FIELDSTONE_QUARRY);
      expect(zone.pickedTarget, isNotNull);
      world.exploreZone();
      expect(zone.pickedTarget, isNull);
      expect(world.isExploringZoneViewed(), isTrue);
      session.dispose();
    });
  });

  group('saves', () {
    test(
      'node state, clocks, road damage and the pick survive a round trip',
      () {
        final world = freshWorld();
        final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
        find(zone, world, NodeId.SOUTHGLEN_ROOT_CELLAR);
        nodes.poolFor(zone, EntityId.FIELD_RAT)!.count = 6;
        zone.nodes[NodeId.SOUTHGLEN_NORTH_PASTURE] = NodeState(damage: 7);
        final road = ZoneTravelGraph.neighbours(ZoneId.TUTORIAL_FARM).first;
        zone.pathDamage[road] = 3;
        nodes.applyUpgrade(
          zone.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR]!,
          const RateUpgrade(
            entity: EntityId.CHICKEN,
            rarity: Rarity.EPIC,
            bonus: 0.25,
          ),
        );
        zone.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR]!.explorations = 9;
        zone.pickedTarget = 'node:SOUTHGLEN_FIELDSTONE_QUARRY';

        final back = Zone.fromJson(zone.toJson());
        expect(back.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR]!.discovered, isTrue);
        expect(back.regenClocks[EntityId.FIELD_RAT], t0);
        expect(nodes.poolFor(back, EntityId.FIELD_RAT)!.count, 6);
        expect(back.nodes[NodeId.SOUTHGLEN_NORTH_PASTURE]!.discovered, isFalse);
        expect(back.nodes[NodeId.SOUTHGLEN_NORTH_PASTURE]!.damage, 7);
        expect(back.pathDamage[road], 3);
        final loft = back.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR]!;
        expect(loft.explorations, 9);
        expect(loft.upgrades[EntityId.CHICKEN]?.bonus, 0.25);
        expect(loft.upgrades[EntityId.CHICKEN]?.best, Rarity.EPIC);
        expect(loft.upgrades[EntityId.CHICKEN]?.count, 1);
        expect(back.pickedTarget, 'node:SOUTHGLEN_FIELDSTONE_QUARRY');
      },
    );

    test('a retired Southglen node hands its find to its successor', () {
      final zone = Zone.fromJson({
        'id': 'TUTORIAL_FARM',
        'name': 'Southglen Meadow',
        'permanentEntities': <dynamic>[],
        'discoveredEntities': <dynamic>[],
        'pickedTarget': 'node:SOUTHGLEN_HAYRICK',
        'nodes': {
          'SOUTHGLEN_GRAIN_LOFT': {
            'found': true,
            'damage': 0,
            'surveys': 2,
            'upgrades': {
              'FIELD_RAT': {'bonus': 0.2, 'best': 'RARE', 'count': 1},
              'CHICKEN': {'bonus': 0.1, 'best': 'UNCOMMON', 'count': 1},
            },
          },
          'SOUTHGLEN_ROOT_CELLAR': {
            'damage': 4,
            'surveys': 1,
            'upgrades': {
              'FIELD_RAT': {'bonus': 0.1, 'best': 'EPIC', 'count': 1},
            },
          },
          'SOUTHGLEN_WINDBREAK_ROW': {'damage': 9},
        },
      });
      final cellar = zone.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR]!;
      expect(cellar.discovered, isTrue);
      expect(cellar.explorations, 3);
      expect(cellar.upgrades[EntityId.FIELD_RAT]!.bonus, closeTo(0.3, 1e-9));
      expect(cellar.upgrades[EntityId.FIELD_RAT]!.best, Rarity.EPIC);
      expect(cellar.upgrades[EntityId.FIELD_RAT]!.count, 2);
      // the cellar feeds no chickens, so that upgrade has nowhere to go
      expect(cellar.upgrades.containsKey(EntityId.CHICKEN), isFalse);
      // an unfound retired node passes on its damage, not a find
      final hedgerow = zone.nodes[NodeId.SOUTHGLEN_HEDGEROW]!;
      expect(hedgerow.discovered, isFalse);
      expect(hedgerow.damage, 9);
      expect(zone.pickedTarget, 'node:SOUTHGLEN_ROOT_CELLAR');
      expect(NodeId.inZone(ZoneId.TUTORIAL_FARM), hasLength(6));
    });

    test('a save from when nodes had tiers reads them as found', () {
      final state = NodeState.tryFromJson({
        'rarity': 'RARE',
        'stock': 4,
        'lastUpdated': t0.millisecondsSinceEpoch,
      })!;
      expect(state.discovered, isTrue);
      expect(NodeState.tryFromJson({'stock': 0})!.discovered, isFalse);
    });

    test('a save from before nodes keeps what it had explored', () {
      final json = {
        'id': 'TUTORIAL_FARM',
        'name': 'Southglen Meadow',
        'permanentEntities': <dynamic>[],
        'discoveredEntities': [
          {'id': 'FIELD_RAT', 'count': 37},
          {'id': 'COW', 'count': 0},
        ],
      };
      final zone = Zone.fromJson(json);
      final loft = zone.nodes[NodeId.SOUTHGLEN_ROOT_CELLAR]!;
      expect(loft.discovered, isTrue);
      expect(nodes.poolFor(zone, EntityId.FIELD_RAT)!.count, 37);
      expect(zone.nodes[NodeId.SOUTHGLEN_NORTH_PASTURE]!.discovered, isTrue);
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
