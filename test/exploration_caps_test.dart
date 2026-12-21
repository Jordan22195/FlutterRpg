import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/node_service.dart';

import 'support/explore_nodes.dart';

/// Exploration caps and progress (design/EXPLORATION_NODES.md §4–§5, §8):
/// an entry stops counting at [NodeState.discoveryCap], a discovery's grant
/// stops at the pool cap, progress is a quarter for uncovering plus the
/// rest by discoveries, and saves past the cap are clamped.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final t0 = DateTime(2026, 12, 20, 12);
  const zoneId = ZoneId.TUTORIAL_FARM;
  const cellar = NodeId.SOUTHGLEN_ROOT_CELLAR;
  const rat = NodeEntry(EntityId.FIELD_RAT);
  const cap = NodeState.discoveryCap;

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

  test('the cap is the full-rate count', () {
    expect(cap, NodeService.discoveriesToFullRate.round());
  });

  group('rate cap', () {
    test('discoveries stop counting at the cap, and so does the rate', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = world.zones[zoneId]!;
      final nodes = s.explorationSystem.nodeService;
      for (var i = 0; i < cap + 5; i++) {
        nodes.discover(zone, world, cellar, rat, t0);
      }
      final state = zone.nodes[cellar]!;
      expect(state.discoveriesAt(rat), cap);
      expect(state.isCapped(rat), isTrue);
      expect(
        nodes.rateAt(cellar, rat, state: state),
        closeTo(nodes.baseRateAt(cellar, rat) * cap, 1e-9),
      );
      s.dispose();
    });

    test('a state past the cap rates as capped', () {
      final nodes = NodeService();
      final over = NodeState(discoveries: {rat: cap * 3});
      final at = NodeState(discoveries: {rat: cap});
      expect(
        nodes.rateAt(cellar, rat, state: over),
        nodes.rateAt(cellar, rat, state: at),
      );
    });

    test('a capped entry still grants into the pool', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = world.zones[zoneId]!;
      final nodes = s.explorationSystem.nodeService;
      zone.nodes[cellar] = NodeState(discoveries: {rat: cap});
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT, create: true)!;
      pool.count = 0;
      final grant = nodes.discover(zone, world, cellar, rat, t0);
      expect(grant, greaterThan(0));
      expect(pool.count, grant);
      expect(zone.nodes[cellar]!.discoveriesAt(rat), cap);
      s.dispose();
    });
  });

  group('pool cap', () {
    test('a discovery never stands past the pool cap', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = world.zones[zoneId]!;
      final nodes = s.explorationSystem.nodeService;
      zone.nodes[cellar] = NodeState(discoveries: {rat: cap});
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT, create: true)!;
      final poolCap = nodes.capOfType(zone, EntityId.FIELD_RAT);

      pool.count = poolCap;
      expect(nodes.discover(zone, world, cellar, rat, t0), 0);
      expect(pool.count, poolCap);

      // one short: only the room left is stood
      pool.count = poolCap - 1;
      expect(nodes.discover(zone, world, cellar, rat, t0), 1);
      expect(pool.count, poolCap);
      s.dispose();
    });

    test('a pool already past the cap is left where it is', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = world.zones[zoneId]!;
      final nodes = s.explorationSystem.nodeService;
      zone.nodes[cellar] = NodeState(discoveries: {rat: cap});
      final pool = nodes.poolFor(zone, EntityId.FIELD_RAT, create: true)!;
      final over = nodes.capOfType(zone, EntityId.FIELD_RAT) + 50;
      pool.count = over;
      expect(nodes.discover(zone, world, cellar, rat, t0), 0);
      expect(pool.count, over);
      s.dispose();
    });
  });

  group('progress', () {
    test('an entry: 0, a quarter once uncovered, 1 at the cap', () {
      final state = NodeState();
      expect(state.progressAt(rat), 0);
      state.discoveries[rat] = 1;
      expect(state.progressAt(rat), closeTo(0.25 + 0.75 / cap, 1e-12));
      state.discoveries[rat] = cap ~/ 2;
      expect(state.progressAt(rat), closeTo(0.25 + 0.75 * 0.5, 1e-12));
      state.discoveries[rat] = cap;
      expect(state.progressAt(rat), 1);
      state.discoveries[rat] = cap * 2;
      expect(state.progressAt(rat), 1);
    });

    test('uncovering is worth far more progress than rate', () {
      final nodes = NodeService();
      final state = NodeState(discoveries: {rat: 1});
      final rateShare =
          nodes.rateAt(cellar, rat, state: state) /
          nodes.rateAt(cellar, rat, state: NodeState(discoveries: {rat: cap}));
      expect(state.progressAt(rat), greaterThan(rateShare * 20));
    });

    test('a node is the mean of its entries', () {
      final world = GameSessionFactory()
          .newGame(GameSessionFactory().catalog1())
          .worldData;
      final zone = world.zones[zoneId]!;
      final entries = NodeService.entriesOf(cellar);
      expect(NodeService.nodeProgress(zone, cellar), 0);
      zone.nodes[cellar] = NodeState(discoveries: {entries.first: cap});
      expect(
        NodeService.nodeProgress(zone, cellar),
        closeTo(1 / entries.length, 1e-12),
      );
      zone.nodes[cellar] = fullyExploredState(cellar, times: cap);
      expect(NodeService.nodeProgress(zone, cellar), 1);
    });

    test('a zone weights every entry the same, over every node', () {
      final world = GameSessionFactory()
          .newGame(GameSessionFactory().catalog1())
          .worldData;
      final zone = world.zones[zoneId]!;
      final all = NodeService.explorable(zoneId);
      final entryCount = all.fold<int>(
        0,
        (s, n) => s + NodeService.entriesOf(n).length,
      );
      expect(NodeService.zoneProgress(zone), 0);

      zone.nodes[cellar] = fullyExploredState(cellar, times: cap);
      expect(
        NodeService.zoneProgress(zone),
        closeTo(NodeService.entriesOf(cellar).length / entryCount, 1e-12),
      );

      for (final n in all) {
        zone.nodes[n] = fullyExploredState(n, times: cap);
      }
      expect(NodeService.zoneProgress(zone), closeTo(1, 1e-12));
    });
  });

  group('new finds', () {
    test('uncovering an entity marks it unseen, once', () {
      final s = buildSession();
      final world = s.saveGameData.worldData;
      final zone = world.zones[zoneId]!;
      final nodes = s.explorationSystem.nodeService;
      zone.unseenFinds.clear();
      zone.nodes.remove(cellar);
      zone.discoveredEntities.removeWhere((e) => e.id == EntityId.FIELD_RAT);
      zone.regenClocks.remove(EntityId.FIELD_RAT);
      for (final n in NodeService.explorable(zoneId)) {
        zone.nodes[n]?.discoveries.removeWhere(
          (e, _) => e.entity == EntityId.FIELD_RAT,
        );
      }
      nodes.discover(zone, world, cellar, rat, t0);
      expect(zone.unseenFinds, contains(EntityId.FIELD_RAT));
      // seen, then found again: it stays seen
      zone.unseenFinds.remove(EntityId.FIELD_RAT);
      nodes.discover(zone, world, cellar, rat, t0);
      expect(zone.unseenFinds, isEmpty);
      s.dispose();
    });

    test('unseen finds round-trip through a save', () {
      final world = GameSessionFactory()
          .newGame(GameSessionFactory().catalog1())
          .worldData;
      final zone = world.zones[zoneId]!;
      zone.unseenFinds
        ..clear()
        ..addAll({EntityId.FIELD_RAT, EntityId.CHICKEN});
      final loaded = Zone.fromJson(zone.toJson());
      expect(loaded.unseenFinds, {EntityId.FIELD_RAT, EntityId.CHICKEN});
    });
  });

  group('saves', () {
    test('discoveries past the cap are clamped on load', () {
      final state = NodeState.tryFromJson({
        'discoveries': {'FIELD_RAT': cap + 40, 'FIELD_RAT#2': 7},
      })!;
      expect(state.discoveriesAt(rat), cap);
      expect(state.discoveriesAt(const NodeEntry(EntityId.FIELD_RAT, 2)), 7);
    });

    test('old surveys past the cap are clamped too', () {
      final state = NodeState.tryFromJson({'surveys': cap * 50}, node: cellar)!;
      for (final e in state.discoveries.keys) {
        expect(state.discoveriesAt(e), lessThanOrEqualTo(cap));
      }
    });

    test('absorbing a retired node clamps the sum', () {
      final into = NodeState(discoveries: {rat: cap - 10});
      into.absorb(NodeState(discoveries: {rat: 30}), [rat]);
      expect(into.discoveriesAt(rat), cap);
    });

    test('a zone save round-trips clamped', () {
      final world = GameSessionFactory()
          .newGame(GameSessionFactory().catalog1())
          .worldData;
      final zone = world.zones[zoneId]!;
      zone.nodes[cellar] = NodeState(discoveries: {rat: cap + 25});
      final loaded = Zone.fromJson(zone.toJson());
      expect(loaded.nodes[cellar]!.discoveriesAt(rat), cap);
    });
  });
}
