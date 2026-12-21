import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';

class WorldData {
  final Map<ZoneId, Zone> zones;

  /// Every entity the player has ever found in a zone, kept after the last
  /// one is cleared — what lets an item's "Dropped by" keep naming a
  /// monster you have met rather than hiding it again as "???".
  final Set<EntityId> seenEntities;

  /// Every road the player has opened a path along, by
  /// [ZoneTravelGraph.roadKey]. A road is known both ways, and the zones at
  /// either end of a known road are the zones the player has found — see
  /// [knownZones]. The map draws only these, and routes only over them.
  final Set<(ZoneId, ZoneId)> discoveredRoads;

  /// True for a save written before roads were discovered at all. It has no
  /// record of which zones the player had opened, so GameSessionFactory.create
  /// rebuilds one from the old level gates and clears this.
  bool needsRoadMigration;

  /// The zones whose dungeon key has dropped, which opens that zone's
  /// dungeon for good (design/EXPLORATION_NODES.md §6, "Dungeon key").
  final Set<ZoneId> dungeonKeys;

  /// True for a save written before dungeon keys. Its dungeons opened on
  /// exploration, so GameSessionFactory.create grants the key to every zone
  /// whose dungeon a player there could already enter, and clears this.
  bool needsDungeonKeyMigration;

  WorldData({
    required this.zones,
    Set<EntityId>? seenEntities,
    Set<(ZoneId, ZoneId)>? discoveredRoads,
    this.needsRoadMigration = false,
    Set<ZoneId>? dungeonKeys,
    this.needsDungeonKeyMigration = false,
  }) : seenEntities = seenEntities ?? <EntityId>{},
       discoveredRoads = discoveredRoads ?? <(ZoneId, ZoneId)>{},
       dungeonKeys = dungeonKeys ?? <ZoneId>{};

  /// Whether [zone]'s dungeon is open: its key has dropped, or the zone's
  /// dungeon needs no key at all.
  bool dungeonOpen(ZoneId zone) =>
      zone.definition.dungeonKey == null || dungeonKeys.contains(zone);

  /// Where every player starts: the one zone known before any road is.
  static const ZoneId startingZone = ZoneId.TUTORIAL_FARM;

  /// Whether the road between [a] and [b] has been opened.
  bool isRoadKnown(ZoneId a, ZoneId b) =>
      discoveredRoads.contains(ZoneTravelGraph.roadKey(a, b));

  /// Opens the road between [a] and [b], both ways. False when it already
  /// was.
  bool discoverRoad(ZoneId a, ZoneId b) =>
      discoveredRoads.add(ZoneTravelGraph.roadKey(a, b));

  /// Every zone the player has found: the starting zone, both ends of each
  /// known road, and the dev zones, which sit outside the road graph.
  Set<ZoneId> get knownZones => {
    startingZone,
    for (final (a, b) in discoveredRoads) ...[a, b],
    for (final z in ZoneId.values)
      if (ZoneTravelGraph.isFreeZone(z)) z,
  };

  Map<String, dynamic> toJson() {
    return {
      'zones': zones.map(
        (zoneId, zone) => MapEntry(zoneId.name, zone.toJson()),
      ),
      // sorted, so a save diffs cleanly
      'seenEntities': [for (final id in seenEntities) id.name]..sort(),
      'discoveredRoads': [
        for (final road in discoveredRoads) ZoneTravelGraph.encodeRoad(road),
      ]..sort(),
      'dungeonKeys': [for (final z in dungeonKeys) z.name]..sort(),
    };
  }

  factory WorldData.fromJson(Map<String, dynamic> json) {
    final rawZones = json['zones'];

    if (rawZones is! Map) {
      throw FormatException('Missing or invalid "zones". Expected object.');
    }

    final zones = <ZoneId, Zone>{};

    for (final entry in rawZones.entries) {
      final rawZoneId = entry.key;
      final rawZone = entry.value;

      if (rawZoneId is! String) {
        throw FormatException('Invalid zone id key. Expected String.');
      }

      if (rawZone is! Map<String, dynamic>) {
        throw FormatException('Invalid zone data for "$rawZoneId".');
      }

      // a zone the catalog no longer has is dropped, not thrown on: every
      // save carries an entry for every zone, so one retired or renamed-
      // without-an-alias zone would otherwise fail the whole load and the
      // bootstrap would start a new game over the player's save. a renamed
      // zone resolves through [ZoneId.renamed]; anything missing afterwards
      // is rebuilt from the catalog by GameSessionFactory.create
      final zoneId = ZoneId.byName(rawZoneId);
      if (zoneId == null) continue;

      final zone = Zone.fromJson({...rawZone, 'id': zoneId.name});
      zones[zoneId] = zone;
    }

    final seen = <EntityId>{};
    final rawSeen = json['seenEntities'];
    if (rawSeen is List) {
      final byName = EntityId.values.asNameMap();
      for (final raw in rawSeen) {
        // a retired id is dropped rather than failing the load
        final id = raw is String ? byName[raw] : null;
        if (id != null) seen.add(id);
      }
    } else {
      // migration: a save from before the list starts it from everything
      // standing found in its zones now — the best record it has
      for (final zone in zones.values) {
        for (final e in zone.discoveredEntities) {
          seen.add(e.id);
        }
      }
    }

    // a save from before roads were discovered has no list at all; an empty
    // one is a player who simply hasn't opened a path yet
    final roads = <(ZoneId, ZoneId)>{};
    final rawRoads = json['discoveredRoads'];
    if (rawRoads is List) {
      for (final raw in rawRoads) {
        // a road whose zones are gone (or no longer meet) is dropped
        final road = raw is String ? ZoneTravelGraph.decodeRoad(raw) : null;
        if (road != null) roads.add(road);
      }
    }

    // a save from before dungeon keys has no list; GameSessionFactory.create
    // grants the dungeons it could already enter
    final keys = <ZoneId>{};
    final rawKeys = json['dungeonKeys'];
    if (rawKeys is List) {
      for (final raw in rawKeys) {
        final id = raw is String ? ZoneId.byName(raw) : null;
        if (id != null) keys.add(id);
      }
    }

    return WorldData(
      zones: zones,
      seenEntities: seen,
      discoveredRoads: roads,
      needsRoadMigration: rawRoads is! List,
      dungeonKeys: keys,
      needsDungeonKeyMigration: rawKeys is! List,
    );
  }
}
