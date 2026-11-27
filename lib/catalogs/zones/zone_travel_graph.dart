import 'package:rpg/catalogs/zones/zone_id.dart';

/// The world map as a weighted graph: how long moving on it takes.
///
/// This is the one genuinely behavioural half of the old `ZoneCatalog`: zone
/// *definitions* now hang off [ZoneId], but travel is a computation over the
/// edges between them, so it stays a service.
class ZoneTravelGraph {
  /// How long each road takes to walk, recorded per direction.
  static const Map<ZoneId, Map<ZoneId, TravelEdge>> _connections = {
    ZoneId.TUTORIAL_FARM: {
      ZoneId.SOUTHWOOD_FOREST: TravelEdge(time: Duration(milliseconds: 2500)),
    },
    ZoneId.SOUTHWOOD_FOREST: {
      ZoneId.TUTORIAL_FARM: TravelEdge(time: Duration(milliseconds: 2500)),
      ZoneId.SOUTH_HAVEN: TravelEdge(time: Duration(seconds: 5)),
      // south-west down to the river
      ZoneId.REEDWATER_VALE: TravelEdge(time: Duration(seconds: 5)),
    },
    ZoneId.REEDWATER_VALE: {
      ZoneId.SOUTHWOOD_FOREST: TravelEdge(time: Duration(seconds: 5)),
      // west, following the river down to its mouth
      ZoneId.MUDMOUTH_DELTA: TravelEdge(time: Duration(seconds: 5)),
    },
    ZoneId.MUDMOUTH_DELTA: {
      ZoneId.REEDWATER_VALE: TravelEdge(time: Duration(seconds: 5)),
      // south along the shore to open sea
      ZoneId.SALTWIND_COAST: TravelEdge(time: Duration(seconds: 5)),
    },
    ZoneId.SALTWIND_COAST: {
      ZoneId.MUDMOUTH_DELTA: TravelEdge(time: Duration(seconds: 5)),
    },
    ZoneId.SOUTH_HAVEN: {
      ZoneId.SOUTHWOOD_FOREST: TravelEdge(time: Duration(seconds: 5)),
      ZoneId.FOREST_MINE: TravelEdge(time: Duration(milliseconds: 500)),
      ZoneId.DARKWOOD_FOREST: TravelEdge(time: Duration(milliseconds: 7500)),
      ZoneId.SWAMP: TravelEdge(time: Duration(seconds: 10)),
    },
    ZoneId.FOREST_MINE: {
      ZoneId.SOUTH_HAVEN: TravelEdge(time: Duration(seconds: 5)),
      // down the shaft to the second level
      ZoneId.FOREST_MINE_DEPTHS: TravelEdge(time: Duration(milliseconds: 2500)),
    },
    ZoneId.FOREST_MINE_DEPTHS: {
      ZoneId.FOREST_MINE: TravelEdge(time: Duration(milliseconds: 2500)),
    },
    ZoneId.DARKWOOD_FOREST: {
      ZoneId.SOUTH_HAVEN: TravelEdge(time: Duration(milliseconds: 7500)),
      // south, down out of the trees into the hollow
      ZoneId.MISTGRAVE_HOLLOW: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.MISTGRAVE_HOLLOW: {
      ZoneId.DARKWOOD_FOREST: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.SWAMP: {
      ZoneId.SOUTH_HAVEN: TravelEdge(time: Duration(seconds: 10)),
      ZoneId.FOOTHILLS: TravelEdge(time: Duration(milliseconds: 12500)),
      ZoneId.MAPLEWATER_LAKE: TravelEdge(time: Duration(seconds: 10)),
    },
    ZoneId.MAPLEWATER_LAKE: {
      ZoneId.SWAMP: TravelEdge(time: Duration(seconds: 10)),
      // up the slope to the yews
      ZoneId.YEW_GROVE: TravelEdge(time: Duration(seconds: 5)),
      // the village is a short walk round the shore
      ZoneId.MAPLEWATER_VILLAGE: TravelEdge(time: Duration(milliseconds: 2500)),
    },
    ZoneId.YEW_GROVE: {
      ZoneId.MAPLEWATER_LAKE: TravelEdge(time: Duration(seconds: 5)),
      ZoneId.MAGIC_GROVE: TravelEdge(time: Duration(seconds: 5)),
    },
    ZoneId.MAGIC_GROVE: {
      ZoneId.YEW_GROVE: TravelEdge(time: Duration(seconds: 5)),
    },
    ZoneId.MAPLEWATER_VILLAGE: {
      ZoneId.MAPLEWATER_LAKE: TravelEdge(time: Duration(milliseconds: 2500)),
    },
    ZoneId.FOOTHILLS: {
      ZoneId.SWAMP: TravelEdge(time: Duration(milliseconds: 12500)),
      ZoneId.COPPERDUST_FLATS: TravelEdge(time: Duration(seconds: 10)),
      ZoneId.IRON_GATE_CITY: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.IRON_GATE_CITY: {
      ZoneId.FOOTHILLS: TravelEdge(time: Duration(milliseconds: 7500)),
      // the city sits just outside the hills: a short walk out of town
      ZoneId.IRONROOT_HILLS: TravelEdge(time: Duration(milliseconds: 2500)),
    },
    ZoneId.IRONROOT_HILLS: {
      ZoneId.IRON_GATE_CITY: TravelEdge(time: Duration(milliseconds: 2500)),
      ZoneId.IRONROOT_MINE: TravelEdge(time: Duration(milliseconds: 2500)),

      // north-east up into the mountains
      ZoneId.GREYSPINE_MOUNTAIN: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.IRONROOT_MINE: {
      ZoneId.IRONROOT_HILLS: TravelEdge(time: Duration(milliseconds: 2500)),
    },
    ZoneId.COPPERDUST_FLATS: {
      ZoneId.FOOTHILLS: TravelEdge(time: Duration(seconds: 10)),
      ZoneId.REDWALL_BLUFFS: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.REDWALL_BLUFFS: {
      ZoneId.COPPERDUST_FLATS: TravelEdge(time: Duration(milliseconds: 7500)),
      // south-east up into the ash
      ZoneId.ASHRIDGE_MOUNTAINS: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.GREYSPINE_MOUNTAIN: {
      ZoneId.IRONROOT_HILLS: TravelEdge(time: Duration(milliseconds: 7500)),
      ZoneId.SADDLEGATE: TravelEdge(time: Duration(milliseconds: 2500)),
      ZoneId.FROSTCROWN_PEAKS: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    // the pass town joins the two ranges: a short walk down into either
    ZoneId.SADDLEGATE: {
      ZoneId.GREYSPINE_MOUNTAIN: TravelEdge(time: Duration(milliseconds: 2500)),
      ZoneId.ASHRIDGE_MOUNTAINS: TravelEdge(time: Duration(milliseconds: 2500)),
      ZoneId.STORMCROWN_PEAKS: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.ASHRIDGE_MOUNTAINS: {
      ZoneId.REDWALL_BLUFFS: TravelEdge(time: Duration(milliseconds: 7500)),
      ZoneId.SADDLEGATE: TravelEdge(time: Duration(milliseconds: 2500)),
      ZoneId.MOLTENSPIRE_PEAKS: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.FROSTCROWN_PEAKS: {
      ZoneId.GREYSPINE_MOUNTAIN: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.STORMCROWN_PEAKS: {
      ZoneId.SADDLEGATE: TravelEdge(time: Duration(milliseconds: 7500)),
    },
    ZoneId.MOLTENSPIRE_PEAKS: {
      ZoneId.ASHRIDGE_MOUNTAINS: TravelEdge(time: Duration(milliseconds: 7500)),
    },
  };

  /// The key a road is known by, whichever end it is named from: the pair
  /// ordered by enum index, so (a, b) and (b, a) are the same road.
  static (ZoneId, ZoneId) roadKey(ZoneId a, ZoneId b) =>
      a.index <= b.index ? (a, b) : (b, a);

  /// A road key as it is written to a save: both names, '|'-joined.
  static String encodeRoad((ZoneId, ZoneId) road) =>
      '${road.$1.name}|${road.$2.name}';

  /// Reads [encodeRoad] back, through [ZoneId.byName] so a renamed zone
  /// still resolves. Null when either end no longer exists or the two are
  /// no longer neighbours.
  static (ZoneId, ZoneId)? decodeRoad(String raw) {
    final parts = raw.split('|');
    if (parts.length != 2) return null;
    final a = ZoneId.byName(parts[0]);
    final b = ZoneId.byName(parts[1]);
    if (a == null || b == null || _edge(a, b) == null) return null;
    return roadKey(a, b);
  }

  /// The neighbours one road away from [zone].
  static List<ZoneId> neighbours(ZoneId zone) {
    final out = <ZoneId>[...?_connections[zone]?.keys];
    // a road recorded only the other way is still a road
    _connections.forEach((from, destinations) {
      if (destinations.containsKey(zone) && !out.contains(from)) out.add(from);
    });
    return out;
  }

  /// The Exploration level it takes to find the road from [from] to [to]:
  /// the road's own [TravelEdge.discoveryLevel] when it sets one, otherwise
  /// the exploration level of the zone it leads to. 0 when they aren't
  /// neighbours.
  static int discoveryLevelOf(ZoneId from, ZoneId to) {
    final edge = _edge(from, to);
    if (edge == null) return 0;
    return edge.discoveryLevel ?? to.definition.explorationLevel;
  }

  /// Unique travel edges (each bidirectional pair listed once), for
  /// drawing the path graph on the map.
  static List<(ZoneId, ZoneId)> travelEdges() {
    final seen = <String>{};
    final edges = <(ZoneId, ZoneId)>[];
    _connections.forEach((from, destinations) {
      for (final to in destinations.keys) {
        final key = ([from.index, to.index]..sort()).join('-');
        if (seen.add(key)) edges.add((from, to));
      }
    });
    return edges;
  }

  /// How long the single hop [from] -> [to] takes. Zero when the two aren't
  /// neighbours — a missing road is not a free one but no road at all, and
  /// every caller has already checked the road exists.
  ///
  /// Directional on purpose. The times are recorded per direction and are
  /// not always symmetric — South Haven down to the mine is half a second,
  /// the climb back up is five — so the number a road is labelled with
  /// depends on which way you're about to walk it. Falls back to the reverse
  /// direction when only one is recorded, so a road is never left untimed.
  static Duration edgeTravelTime(ZoneId from, ZoneId to) {
    return _edge(from, to)?.time ?? Duration.zero;
  }

  /// The road between two neighbours, taken in the direction it is recorded
  /// and falling back to the reverse. Null when they aren't neighbours.
  static TravelEdge? _edge(ZoneId from, ZoneId to) {
    return _connections[from]?[to] ?? _connections[to]?[from];
  }

  /// Zones outside the travel graph, reachable from anywhere instantly.
  static const Set<ZoneId> _devZones = {
    ZoneId.DEV_FOREST,
    ZoneId.DEV_DUNGEON_TESTING,
  };

  /// Whether [zone] sits outside the travel graph and so is free to reach.
  static bool isFreeZone(ZoneId zone) => _devZones.contains(zone);

  /// The quickest route from [from] to [to], both ends included. A single
  /// element means you are already there; an empty list means unreachable.
  /// A dev zone is one free step from anywhere, so it resolves to `[from, to]`.
  ///
  /// Dijkstra rather than a breadth-first walk: the graph's roads take very
  /// different times (half a second vs five), so the route with the fewest
  /// hops is not always the quickest one.
  ///
  /// With [known] set, only those roads (see [roadKey]) can be walked: the
  /// player's route runs over the roads they have found, never through a
  /// place they have yet to discover.
  static List<ZoneId> travelPath(
    ZoneId from,
    ZoneId to, {
    Set<(ZoneId, ZoneId)>? known,
  }) {
    if (from == to) return [from];
    if (isFreeZone(from) || isFreeZone(to)) return [from, to];

    final best = <ZoneId, int>{from: 0};
    final cameFrom = <ZoneId, ZoneId>{};
    final settled = <ZoneId>{};

    while (true) {
      // the graph is a handful of nodes, so a linear scan for the nearest
      // unsettled node is cheaper than maintaining a heap
      ZoneId? current;
      int? currentCost;
      best.forEach((zone, cost) {
        if (!settled.contains(zone) &&
            (currentCost == null || cost < currentCost!)) {
          current = zone;
          currentCost = cost;
        }
      });
      if (current == null) return const [];

      final zone = current!;
      if (zone == to) break;
      settled.add(zone);

      for (final edge in (_connections[zone] ?? const {}).entries) {
        if (known != null && !known.contains(roadKey(zone, edge.key))) {
          continue;
        }
        final total = currentCost! + edge.value.time.inMicroseconds;
        final cheapest = best[edge.key];
        if (cheapest == null || total < cheapest) {
          best[edge.key] = total;
          cameFrom[edge.key] = zone;
        }
      }
    }

    final path = <ZoneId>[to];
    var step = to;
    while (step != from) {
      step = cameFrom[step]!;
      path.insert(0, step);
    }
    return path;
  }

  /// Whether there is any road at all from [from] to [to]. Being where you
  /// already are counts; the dev zones are reachable from everywhere.
  static bool isReachable(
    ZoneId from,
    ZoneId to, {
    Set<(ZoneId, ZoneId)>? known,
  }) {
    return travelPath(from, to, known: known).isNotEmpty;
  }

  /// How long the trip from [from] to [to] takes, summing the time of each
  /// road along the quickest route. The dev zones are entered and left
  /// instantly. Returns [Duration.zero] when no path exists.
  ///
  /// Walking is free: the trip costs time, not stamina. Stamina only goes
  /// into a walk when the player boosts it, and that is charged by the
  /// boost as it runs, the same as for any other action.
  Duration travelTime(ZoneId from, ZoneId to, {Set<(ZoneId, ZoneId)>? known}) {
    if (from == to) return Duration.zero;
    if (isFreeZone(from) || isFreeZone(to)) return Duration.zero;

    final path = travelPath(from, to, known: known);
    if (path.length < 2) return Duration.zero;

    var total = Duration.zero;
    for (var i = 0; i < path.length - 1; i++) {
      total += _connections[path[i]]![path[i + 1]]!.time;
    }
    return total;
  }

  /// Hops between [from] and [to] along the quickest route; 0 when they are
  /// the same zone, -1 when unreachable.
  static int travelHops(
    ZoneId from,
    ZoneId to, {
    Set<(ZoneId, ZoneId)>? known,
  }) {
    final path = travelPath(from, to, known: known);
    return path.isEmpty ? -1 : path.length - 1;
  }
}

/// One road on the world map: how long it takes to walk.
///
/// Walking a road costs nothing but the time. Stamina only goes into a walk
/// when the player boosts it, which the boost charges as it runs.
class TravelEdge {
  const TravelEdge({required this.time, this.discoveryLevel});

  /// How long walking it takes, before the speed stat and any boost cut it.
  final Duration time;

  /// The Exploration level it takes to find this road while exploring the
  /// zone it starts from. Null leaves it at the exploration level of the
  /// zone it leads to — see [ZoneTravelGraph.discoveryLevelOf].
  final int? discoveryLevel;
}
