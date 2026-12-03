import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/hidden_cache_loot.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/model/node_state.dart';
import 'package:rpg/catalogs/zones/model/zone.dart';
import 'package:rpg/catalogs/zones/nodes/node_id.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/node_service.dart';

// The explorer's chest: a one-time reward in every wild zone, waiting once
// every node there is found and (dungeon entrances aside) has a full
// progress bar. It pays a big haul of the zone's own crafting resources and
// a guaranteed Explorer's piece a tier above the zone's hidden caches.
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

  void exploreFully(Zone zone, {NodeId? except}) {
    for (final n in NodeId.inZone(zone.id)) {
      if (n == except) continue;
      zone.nodes[n] = NodeState(
        discovered: true,
        explorations: NodeService.explorationsToFill(n),
      );
    }
  }

  test('a zone is fully explored only once every node is found and filled', () {
    final session = buildSession();
    final zone = session
        .saveGameData
        .worldData
        .zones[session.saveGameData.playerData.currentZoneId]!;
    final nodes = NodeId.inZone(zone.id);
    expect(nodes, isNotEmpty);
    expect(NodeService.isFullyExplored(zone), isFalse);

    final explorable = nodes.firstWhere((n) => !NodeService.isDungeon(n));
    exploreFully(zone, except: explorable);
    expect(NodeService.isFullyExplored(zone), isFalse);
    expect(NodeService.exploredCount(zone).done, nodes.length - 1);

    // found but one exploration short of a full bar still isn't explored
    zone.nodes[explorable] = NodeState(
      discovered: true,
      explorations: NodeService.explorationsToFill(explorable) - 1,
    );
    expect(NodeService.isFullyExplored(zone), isFalse);

    zone.nodes[explorable]!.explorations++;
    expect(NodeService.isFullyExplored(zone), isTrue);
    session.dispose();
  });

  test('a found dungeon entrance counts without a bar', () {
    final dungeonNode = NodeId.values.firstWhere(
      (n) => n.definition.zone != ZoneId.NULL && NodeService.isDungeon(n),
    );
    final zone = Zone(
      id: dungeonNode.definition.zone,
      name: 'test',
      discoveredEntities: [],
      permanentEntities: [],
    );
    exploreFully(zone);
    zone.nodes[dungeonNode] = NodeState(discovered: true);
    expect(NodeService.isFullyExplored(zone), isTrue);
  });

  test('the chest waits once fully explored and opens once ever', () {
    final session = buildSession();
    final save = session.saveGameData;
    final zoneId = save.playerData.currentZoneId;
    save.playerData.currentZoneViewId = zoneId;
    final world = session.worldController;

    expect(world.explorersChestWaiting, isFalse);
    expect(world.openExplorersChest(), isEmpty);

    exploreFully(save.worldData.zones[zoneId]!);
    expect(world.explorersChestWaiting, isTrue);

    final loot = world.openExplorersChest();
    expect(world.explorersChestWaiting, isFalse);
    expect(world.explorersChestClaimed, isTrue);

    final lining = {for (final l in zoneResourceDropTable(zoneId)) l.id};
    final tier = explorersChestTier(zoneId);
    final gear = {for (final l in explorersGearDropTable(tier)) l.id};
    expect(
      loot.map((l) => l.id).toSet().difference({...lining, ...gear}),
      isEmpty,
    );
    // exactly one Explorer's piece, for certain, and into the bag
    expect(
      loot
          .where((l) => gear.contains(l.id))
          .fold<int>(0, (s, l) => s + l.count),
      1,
    );
    expect(
      save.inventoryData.equipment.any((e) => gear.contains(e.id)),
      isTrue,
    );

    // a big haul: many cache linings' worth at bigger stacks
    final cacheDef =
        hiddenCacheOf(zoneId)!.definition as HiddenCacheEntityDefinition;
    final lined = loot
        .where((l) => lining.contains(l.id))
        .fold<int>(0, (s, l) => s + l.count);
    expect(
      lined,
      greaterThanOrEqualTo(
        cacheDef.liningRolls *
            explorersChestLiningMultiplier *
            explorersChestStackMultiplier,
      ),
    );

    // never again
    expect(world.openExplorersChest(), isEmpty);
    session.dispose();
  });

  test('the chest pays a tier above the zone\'s caches, capped at the top', () {
    for (final zone in ZoneId.values) {
      final cache = hiddenCacheOf(zone);
      if (cache == null) continue;
      final cacheTier = (cache.definition as HiddenCacheEntityDefinition).tier;
      final expected = cacheTier == SkillingGearTier.MASTER
          ? SkillingGearTier.MASTER
          : SkillingGearTier.values[cacheTier.index + 1];
      expect(explorersChestTier(zone), expected, reason: zone.name);
      final icon =
          explorersChestIcon(zone).definition as HiddenCacheEntityDefinition;
      expect(icon.tier, expected, reason: zone.name);
    }
  });

  test('an opened chest stays opened through a save', () {
    final zone = Zone(
      id: ZoneId.values.firstWhere((z) => hiddenCacheOf(z) != null),
      name: 'test',
      discoveredEntities: [],
      permanentEntities: [],
      explorersChestClaimed: true,
    );
    expect(Zone.fromJson(zone.toJson()).explorersChestClaimed, isTrue);
    final fresh = Zone(
      id: zone.id,
      name: 'test',
      discoveredEntities: [],
      permanentEntities: [],
    );
    expect(fresh.toJson().containsKey('explorersChestClaimed'), isFalse);
    expect(Zone.fromJson(fresh.toJson()).explorersChestClaimed, isFalse);
  });
}
