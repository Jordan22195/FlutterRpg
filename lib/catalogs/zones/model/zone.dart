import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';
import 'package:rpg/catalogs/zones/zone_travel_graph.dart';

class Zone {
  final ZoneId id;
  final String name;
  final List<Entity> permanentEntities;
  final List<Entity> discoveredEntities;

  /// Items turned up by the current explore session in this zone. Mirrors
  /// the encounter screen's session drops: the finds also go to the player
  /// inventory, and this list is session-scoped rather than saved.
  final InventoryData discoveredItems;

  /// Paths exploring here has turned up and the player has yet to open: each
  /// the neighbour it leads to. Opening one reveals the road and the zone at
  /// its end. A town finds none this way — its signpost reads its roads off
  /// the player's level instead.
  final List<ZoneId> pendingPaths;

  /// Explores made here, while a path was there to find, since one last
  /// turned up. Reaching the pity threshold forces the next find.
  int pathPity;

  Zone({
    required this.id,
    required this.name,
    required this.discoveredEntities,
    required this.permanentEntities,
    InventoryData? discoveredItems,
    List<ZoneId>? pendingPaths,
    this.pathPity = 0,
  }) : discoveredItems = discoveredItems ?? InventoryData(itemMap: {}),
       pendingPaths = pendingPaths ?? <ZoneId>[];

  Map<String, dynamic> toJson() {
    return {
      'id': id.name,
      'name': name,
      'permanentEntities': permanentEntities.map((e) => e.toJson()).toList(),
      'discoveredEntities': discoveredEntities.map((e) => e.toJson()).toList(),
      'pendingPaths': [for (final z in pendingPaths) z.name],
      'pathPity': pathPity,
    };
  }

  factory Zone.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawName = json['name'];
    final rawPermanent = json['permanentEntities'];
    final rawDiscovered = json['discoveredEntities'];

    if (rawId is! String) {
      throw FormatException('Missing or invalid "id". Expected String.');
    }

    if (rawName is! String) {
      throw FormatException('Missing or invalid "name". Expected String.');
    }

    if (rawPermanent is! List) {
      throw FormatException(
        'Missing or invalid "permanentEntities". Expected list.',
      );
    }

    if (rawDiscovered is! List) {
      throw FormatException(
        'Missing or invalid "discoveredEntities". Expected list.',
      );
    }

    final zoneId =
        ZoneId.byName(rawId) ??
        (throw FormatException('Invalid ZoneId "$rawId".'));

    //final permanentEntities = rawPermanent.map((e) {
    //  if (e is! Map<String, dynamic>) {
    //    throw FormatException('Invalid permanent entity entry.');
    //  }
    //  return Entity.fromJson(e);
    // }).toList();

    // entities the current content no longer defines are skipped rather than
    // rejecting the whole save. that is what lets an entity be retired — the
    // campfires that became fire buffs, for instance — without a bespoke
    // migration for every removal.
    //
    // two ways an entity can stop being defined, and both are dropped here:
    // its id is gone from the catalog entirely (Entity.fromJson throws), or
    // the id still exists but this zone's definition no longer lists it —
    // the entity moved zones, or the zone's contents were re-tweaked. every
    // production path into this list rolls the zone's own drop table, so an
    // entity outside the definition is always stale save data.
    final defined = zoneId.definition.definedEntityIds;
    final discoveredEntities = <Entity>[];
    for (final e in rawDiscovered) {
      if (e is! Map<String, dynamic>) {
        throw FormatException('Invalid discovered entity entry.');
      }
      try {
        final entity = Entity.fromJson(e);
        if (!defined.contains(entity.id)) continue;
        discoveredEntities.add(entity);
      } on FormatException {
        continue;
      }
    }

    // a path to a zone that is gone, or no longer a neighbour, is dropped
    final pendingPaths = <ZoneId>[];
    final rawPaths = json['pendingPaths'];
    if (rawPaths is List) {
      final neighbours = ZoneTravelGraph.neighbours(zoneId);
      for (final raw in rawPaths) {
        final to = raw is String ? ZoneId.byName(raw) : null;
        if (to == null || !neighbours.contains(to)) continue;
        if (!pendingPaths.contains(to)) pendingPaths.add(to);
      }
    }
    final rawPity = json['pathPity'];

    // discoveredItems is explore-session state, so it isn't saved: a
    // reloaded zone starts with an empty find list
    return Zone(
      id: zoneId,
      name: rawName,
      permanentEntities: [],
      discoveredEntities: discoveredEntities,
      pendingPaths: pendingPaths,
      pathPity: rawPity is int ? rawPity : 0,
    );
  }
}
