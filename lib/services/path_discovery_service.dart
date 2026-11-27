import 'dart:math';

import '../catalogs/zones/zones.dart';
import '../data/world_data.dart';

/// Finding the roads between zones. A zone is reached only along a road the
/// player has found: exploring a wild or skilling zone turns up a path to a
/// neighbour as one of its finds, and a town's signpost lists each road out
/// once the player's Exploration reaches it. Opening a path makes the road
/// known both ways and the zone at its end appear on the map.
///
/// Every road has a discovery level ([ZoneTravelGraph.discoveryLevelOf]),
/// by default the exploration level of the zone it leads to. The zone's own
/// exploration level no longer gates entering it; finding the road does.
class PathDiscoveryService {
  /// The chance an explore turns up a path when one is there to find.
  static double pathFindChance = 1 / 8;

  /// Explores, with a path there to find, after which one is found for sure.
  /// The counter is the zone's [Zone.pathPity].
  static int pathPityExplores = 20;

  final Random _random;

  PathDiscoveryService({Random? random}) : _random = random ?? Random();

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
  /// [level] each time, or the paths exploring a zone has turned up.
  List<ZoneId> openablePaths(ZoneId zone, WorldData world, int level) {
    if (usesSignpost(zone)) return eligiblePaths(zone, world, level);
    return List.unmodifiable(world.zones[zone]?.pendingPaths ?? const []);
  }

  /// How many of [zone]'s roads are known, out of how many it has.
  ({int known, int total}) roadCount(ZoneId zone, WorldData world) {
    final roads = ZoneTravelGraph.neighbours(zone);
    return (
      known: roads.where((to) => world.isRoadKnown(zone, to)).length,
      total: roads.length,
    );
  }

  /// Rolls for a path at the end of [explores] explores of [zone]. On a find
  /// the cheapest eligible road becomes a path tile in the zone and its pity
  /// resets; otherwise the pity counts the explores. At most one path a call,
  /// so a long offline settle still leaves each reveal to be seen.
  ///
  /// Null, touching nothing, in a town or when no road is there to find.
  ZoneId? rollExplore(
    ZoneId zone,
    WorldData world,
    int level, {
    int explores = 1,
  }) {
    if (explores <= 0 || usesSignpost(zone)) return null;
    final state = world.zones[zone];
    if (state == null) return null;
    final eligible = eligiblePaths(zone, world, level);
    if (eligible.isEmpty) return null;

    final remaining = pathPityExplores - state.pathPity;
    final found =
        explores >= remaining ||
        _random.nextDouble() < 1 - pow(1 - pathFindChance, explores);
    if (!found) {
      state.pathPity = min(state.pathPity + explores, pathPityExplores - 1);
      return null;
    }
    state.pathPity = 0;
    state.pendingPaths.add(eligible.first);
    return eligible.first;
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

  /// Rebuilds the known roads for a save from before roads were discovered:
  /// every road the old rules would have let the player walk counts as
  /// found. Walking out from the starting zone (and the zone the player is
  /// in), a road is kept when the zone it leads to meets its old gate —
  /// [explorationLevel] at least that zone's exploration level. Skill gates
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
        if (to.definition.explorationLevel > explorationLevel) continue;
        world.discoverRoad(zone, to);
        queue.add(to);
      }
    }
    world.needsRoadMigration = false;
  }
}
