import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';
import 'package:rpg/catalogs/zones/zone_travel_graph.dart';
import 'package:rpg/catalogs/zones/nodes/node_id.dart';
import 'package:rpg/catalogs/zones/model/node_state.dart';

class Zone {
  final ZoneId id;
  final String name;
  final List<Entity> permanentEntities;

  /// What exploring has turned up here and stands for good: one farm pool
  /// per entity type a found node feeds (its count is what stands, grown at
  /// the zone's total rate for it), found dungeons, and hidden caches
  /// waiting to be opened.
  final List<Entity> discoveredEntities;

  /// Items turned up by the current explore session in this zone. Mirrors
  /// the encounter screen's session drops: the finds also go to the player
  /// inventory, and this list is session-scoped rather than saved.
  final InventoryData discoveredItems;

  /// Every node exploring here has rolled an entity on, with its
  /// discoveries. A node with no entry is untouched. See
  /// design/EXPLORATION_NODES.md.
  final Map<NodeId, NodeState> nodes;

  /// When each farm pool's regen was last worked out up to, by entity.
  /// Regen is lazy: whole periods at the zone's rate since this are added,
  /// and it moves forward by exactly those periods so the part-period
  /// already waited is never lost.
  final Map<EntityId, DateTime> regenClocks;

  /// Explore damage dealt toward each road out of here not yet found, by
  /// the zone it leads to.
  final Map<ZoneId, int> pathDamage;

  /// The node selected on the exploration screen, as `node:NAME`: what the
  /// explore action works on. Null for none picked yet, which reads as the
  /// zone's first unlocked node.
  String? pickedTarget;

  /// Paths an older save had turned up and not yet opened. Nothing adds to
  /// this any more — a road is opened the moment its target falls — and
  /// GameSessionFactory.create opens whatever a save brings in.
  final List<ZoneId> pendingPaths;

  /// Entities exploring has uncovered here that the player hasn't opened
  /// yet: each wears a green "new" dot on its Encounters tile, and the
  /// Encounters tab wears one while any are left
  /// (design/EXPLORATION_NODES.md §7).
  final Set<EntityId> unseenFinds;

  Zone({
    required this.id,
    required this.name,
    required this.discoveredEntities,
    required this.permanentEntities,
    InventoryData? discoveredItems,
    Map<NodeId, NodeState>? nodes,
    Map<EntityId, DateTime>? regenClocks,
    Map<ZoneId, int>? pathDamage,
    this.pickedTarget,
    List<ZoneId>? pendingPaths,
    Set<EntityId>? unseenFinds,
  }) : discoveredItems = discoveredItems ?? InventoryData(itemMap: {}),
       nodes = nodes ?? <NodeId, NodeState>{},
       regenClocks = regenClocks ?? <EntityId, DateTime>{},
       pathDamage = pathDamage ?? <ZoneId, int>{},
       pendingPaths = pendingPaths ?? <ZoneId>[],
       unseenFinds = unseenFinds ?? <EntityId>{};

  Map<String, dynamic> toJson() {
    return {
      'id': id.name,
      'name': name,
      'permanentEntities': permanentEntities.map((e) => e.toJson()).toList(),
      'discoveredEntities': discoveredEntities.map((e) => e.toJson()).toList(),
      'nodes': {
        for (final MapEntry(:key, :value) in nodes.entries)
          key.name: value.toJson(),
      },
      'regenClocks': {
        for (final MapEntry(:key, :value) in regenClocks.entries)
          key.name: value.millisecondsSinceEpoch,
      },
      'pathDamage': {
        for (final MapEntry(:key, :value) in pathDamage.entries)
          key.name: value,
      },
      if (pickedTarget != null) 'pickedTarget': pickedTarget,
      if (unseenFinds.isNotEmpty)
        'unseenFinds': [for (final e in unseenFinds) e.name]..sort(),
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
        // a hidden cache of any tier can turn up anywhere: its tier
        // follows the node explored, not the zone's own table
        if (!defined.contains(entity.id) && entity is! HiddenCacheEntity) {
          continue;
        }
        discoveredEntities.add(entity);
      } on FormatException {
        continue;
      }
    }

    // a retired node hands its state on to its successor; any other node
    // the catalog no longer has, or that has moved to another zone, is
    // dropped
    final nodes = <NodeId, NodeState>{};
    final retired = <NodeId, List<NodeState>>{};
    final rawNodes = json['nodes'];
    if (rawNodes is Map) {
      for (final MapEntry(:key, :value) in rawNodes.entries) {
        if (key is! String) continue;
        final successor = NodeId.retiredSuccessor[key];
        final node = successor ?? NodeId.byName(key);
        if (node == null || node.definition.zone != zoneId) continue;
        final state = NodeState.tryFromJson(value, node: node);
        if (state == null) continue;
        if (successor != null) {
          (retired[node] ??= []).add(state);
        } else {
          nodes[node] = state;
        }
      }
      for (final MapEntry(key: node, value: states) in retired.entries) {
        final into = nodes[node] ??= NodeState();
        for (final s in states) {
          into.absorb(s, node.definition.entries);
        }
      }
    } else {
      _migrateToNodes(zoneId, discoveredEntities, nodes);
    }

    // a clock for an entity the catalog no longer has is dropped; a pool
    // with no clock starts its regen from load
    final regenClocks = <EntityId, DateTime>{};
    final rawClocks = json['regenClocks'];
    if (rawClocks is Map) {
      final byName = EntityId.values.asNameMap();
      for (final MapEntry(:key, :value) in rawClocks.entries) {
        final entity = key is String ? byName[key] : null;
        if (entity == null || value is! int) continue;
        regenClocks[entity] = DateTime.fromMillisecondsSinceEpoch(value);
      }
    }

    final pathDamage = <ZoneId, int>{};
    final rawPathDamage = json['pathDamage'];
    if (rawPathDamage is Map) {
      final neighbours = ZoneTravelGraph.neighbours(zoneId);
      for (final MapEntry(:key, :value) in rawPathDamage.entries) {
        final to = key is String ? ZoneId.byName(key) : null;
        if (to == null || !neighbours.contains(to)) continue;
        if (value is int && value > 0) pathDamage[to] = value;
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

    final rawPicked = json['pickedTarget'];

    // an entity the catalog no longer has is dropped
    final unseenFinds = <EntityId>{};
    final rawUnseen = json['unseenFinds'];
    if (rawUnseen is List) {
      final byName = EntityId.values.asNameMap();
      for (final raw in rawUnseen) {
        final e = raw is String ? byName[raw] : null;
        if (e != null) unseenFinds.add(e);
      }
    }

    // permanent entities are content, not save state: GameSessionFactory
    // .create rebuilds them from the zone definition. shops are the one
    // exception — their shelf and restock time are runtime state, so a shop
    // the definition still places here is rebuilt now with that state laid
    // over it. create() then fills in every other landmark around it.
    final permanentEntities = <Entity>[];
    final placed = zoneId.definition.permanentEntities.toSet();
    for (final e in rawPermanent) {
      if (e is! Map<String, dynamic>) continue;
      final rawEntityId = e['id'];
      if (rawEntityId is! String) continue;
      final entityId = EntityId.values.asNameMap()[rawEntityId];
      if (entityId == null || !placed.contains(entityId)) continue;
      if (entityId.definition is! ShopEntityDefinition) continue;
      if (permanentEntities.any((p) => p.id == entityId)) continue;
      try {
        permanentEntities.add(Entity.fromJson(e));
      } on FormatException {
        // a shelf that no longer parses (an item retired from the catalog)
        // is left for create() to rebuild empty; the shop restocks on view
        continue;
      }
    }

    // discoveredItems is explore-session state, so it isn't saved: a
    // reloaded zone starts with an empty find list
    return Zone(
      id: zoneId,
      name: rawName,
      permanentEntities: permanentEntities,
      discoveredEntities: discoveredEntities,
      nodes: nodes,
      regenClocks: regenClocks,
      pathDamage: pathDamage,
      pickedTarget: rawPicked is String ? _successorTarget(rawPicked) : null,
      pendingPaths: pendingPaths,
      unseenFinds: unseenFinds,
    );
  }

  /// A picked explore target naming a retired node points at its
  /// successor instead.
  static String _successorTarget(String picked) {
    const prefix = 'node:';
    if (!picked.startsWith(prefix)) return picked;
    final successor = NodeId.retiredSuccessor[picked.substring(prefix.length)];
    return successor == null ? picked : '$prefix${successor.name}';
  }

  /// A save from before nodes: each entity exploring had turned up finds
  /// the first node that feeds it, so its farm keeps growing; what stood
  /// stays on the pool. A found dungeon's node is found with it.
  static void _migrateToNodes(
    ZoneId zoneId,
    List<Entity> discovered,
    Map<NodeId, NodeState> nodes,
  ) {
    final zoneNodes = NodeId.inZone(zoneId);
    for (final e in discovered) {
      if (e is! EncounterEntity && e is! DungeonEntity) continue;
      // the first node drawn as it, else the first that feeds it at all
      final named = zoneNodes.where((n) => n.definition.entity == e.id);
      final first = named.isNotEmpty
          ? named
          : zoneNodes.where((n) => n.definition.feeds(e.id));
      if (first.isEmpty) continue;
      nodes[first.first] = NodeState.ofEntities({e.id: 1});
    }
  }
}
