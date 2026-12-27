import '../catalogs/zones/zones.dart';
import '../data/world_data.dart';
import 'node_service.dart';

/// Finding the roads between zones. A zone is reached only along a road the
/// player has found: out in the wild a road is never fought, it waits as a
/// tile that opens once the zone is explored far enough ([percentToOpen]
/// of [NodeService.zonePercent]) and the player's Exploration reaches it,
/// and a town's signpost lists each road out once the player's Exploration
/// reaches it. Opening a path makes the road known both ways and the zone
/// at its end appear on the map.
///
/// Every road has a discovery level ([ZoneTravelGraph.discoveryLevelOf]),
/// by default the exploration level of the zone it leads to. The zone's own
/// exploration level no longer gates entering it; finding the road does.
class PathDiscoveryService {
  PathDiscoveryService();

  /// Whether [zone] finds its roads on a signpost rather than by exploring:
  /// a place with nothing to explore, which is what the explore screen
  /// draws as a town.
  static bool usesSignpost(ZoneId zone) =>
      zone.definition.discoverableEntities.isEmpty;

  /// The roads out of [zone] the player has the [level] to find and has not
  /// found yet, cheapest first. Excludes any already waiting as a path tile.
  List<ZoneId> eligiblePaths(ZoneId zone, WorldData world, int level) {
    final pending = world.zones[zone]?.pendingPaths ?? const <ZoneId>[];
    final out = [
      for (final to in ZoneTravelGraph.neighbours(zone))
        if (!world.isRoadKnown(zone, to) &&
            !pending.contains(to) &&
            ZoneTravelGraph.discoveryLevelOf(zone, to) <= level)
          to,
    ];
    out.sort(
      (a, b) => ZoneTravelGraph.discoveryLevelOf(
        zone,
        a,
      ).compareTo(ZoneTravelGraph.discoveryLevelOf(zone, b)),
    );
    return out;
  }

  /// The paths in [zone] ready to open: a town's signpost roads, read off
  /// [level] each time; out in the wild, those the zone's explored percent
  /// has earned ([percentToOpen]), and any an older save had turned up.
  List<ZoneId> openablePaths(ZoneId zone, WorldData world, int level) {
    final eligible = eligiblePaths(zone, world, level);
    if (usesSignpost(zone)) return eligible;
    final explored = percentExplored(zone, world);
    return List.unmodifiable([
      ...world.zones[zone]?.pendingPaths ?? const <ZoneId>[],
      for (final to in eligible)
        if (explored >= percentToOpen(zone, to)) to,
    ]);
  }

  /// How far [zone] is explored for its roads, as a whole percent
  /// ([NodeService.zonePercent]).
  static int percentExplored(ZoneId zone, WorldData world) {
    final z = world.zones[zone];
    return z == null ? 0 : NodeService.zonePercent(z);
  }

  /// The percent of [from] explored that opens the road to [to]
  /// (design/EXPLORATION_NODES.md §6): road k of m, cheapest (by discovery
  /// level) first, wants (k+1)/(m+1), rounded up. One road opens at 50%;
  /// two at 34% and 67%. 0 for a road [from] does not have.
  static int percentToOpen(ZoneId from, ZoneId to) {
    final roads = ZoneTravelGraph.neighbours(from).toList()
      ..sort((a, b) {
        final byLevel = ZoneTravelGraph.discoveryLevelOf(
          from,
          a,
        ).compareTo(ZoneTravelGraph.discoveryLevelOf(from, b));
        return byLevel != 0 ? byLevel : a.index.compareTo(b.index);
      });
    final rank = roads.indexOf(to);
    if (rank < 0) return 0;
    return (100 * (rank + 1) / (roads.length + 1) - 1e-9).ceil();
  }

  /// How many of [zone]'s roads are known, out of how many it has.
  ({int known, int total}) roadCount(ZoneId zone, WorldData world) {
    final roads = ZoneTravelGraph.neighbours(zone);
    return (
      known: roads.where((to) => world.isRoadKnown(zone, to)).length,
      total: roads.length,
    );
  }

  /// Opens the path in [from] that leads to [to]: the road becomes known
  /// and the zone at its end is found. False when no such path is waiting.
  bool openPath(ZoneId from, ZoneId to, WorldData world, int level) {
    if (!openablePaths(from, world, level).contains(to)) return false;
    world.zones[from]?.pendingPaths.remove(to);
    world.discoverRoad(from, to);
    // the same road may be waiting at its other end too; it is one road
    world.zones[to]?.pendingPaths.remove(from);
    return true;
  }

  /// The Exploration level each zone was entered at when saves had no roads,
  /// frozen for [migrateRoads]: later retunes of the zones' own levels must
  /// not take a zone away from such a save.
  static const Map<ZoneId, int> _preRoadGates = {
    ZoneId.TUTORIAL_FARM: 1,
    ZoneId.SOUTHWOOD_FOREST: 5,
    ZoneId.SOUTH_HAVEN: 1,
    ZoneId.REEDWATER_VALE: 10,
    ZoneId.MUDMOUTH_DELTA: 15,
    ZoneId.SALTWIND_COAST: 20,
    ZoneId.DARKWOOD_FOREST: 20,
    ZoneId.SWAMP: 25,
    ZoneId.MAPLEWATER_LAKE: 30,
    ZoneId.YEW_GROVE: 40,
    ZoneId.MAGIC_GROVE: 55,
    ZoneId.MAPLEWATER_VILLAGE: 30,
    ZoneId.FOREST_MINE: 15,
    ZoneId.FOREST_MINE_DEPTHS: 25,
    ZoneId.FOOTHILLS: 35,
    ZoneId.COPPERDUST_FLATS: 35,
    ZoneId.MISTGRAVE_HOLLOW: 35,
    ZoneId.IRON_GATE_CITY: 35,
    ZoneId.IRONROOT_HILLS: 50,
    ZoneId.IRONROOT_MINE: 50,
    ZoneId.REDWALL_BLUFFS: 50,
    ZoneId.GREYSPINE_MOUNTAIN: 70,
    ZoneId.ASHRIDGE_MOUNTAINS: 70,
    ZoneId.SADDLEGATE: 70,
    ZoneId.FROSTCROWN_PEAKS: 90,
    ZoneId.STORMCROWN_PEAKS: 90,
    ZoneId.MOLTENSPIRE_PEAKS: 90,
  };

  /// Rebuilds the known roads for a save from before roads were discovered:
  /// every road the old rules would have let the player walk counts as
  /// found. Walking out from the starting zone (and the zone the player is
  /// in), a road is kept when the zone it leads to meets its old gate —
  /// [explorationLevel] at least its level then ([_preRoadGates]). Skill gates
  /// stay on the zones, so they play no part.
  static void migrateRoads(
    WorldData world, {
    required int explorationLevel,
    required ZoneId currentZone,
  }) {
    final seen = <ZoneId>{};
    final queue = <ZoneId>[WorldData.startingZone, currentZone];
    while (queue.isNotEmpty) {
      final zone = queue.removeAt(0);
      if (!seen.add(zone)) continue;
      for (final to in ZoneTravelGraph.neighbours(zone)) {
        final gate = _preRoadGates[to] ?? to.definition.explorationLevel;
        if (gate > explorationLevel) continue;
        world.discoverRoad(zone, to);
        queue.add(to);
      }
    }
    world.needsRoadMigration = false;
  }
}
