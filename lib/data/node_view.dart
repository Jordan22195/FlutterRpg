import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';

/// One entry's cell on a node's tile: its icon and rate once discovered, a
/// "???" while not. Two entries for one entity are two cells.
typedef NodeEntityCell = ({
  NodeEntry entry,
  EntityId entity,
  bool discovered,

  /// What the node adds of it a minute: base × discoveries.
  double perMinute,

  /// How far it is explored, 0..1 (design/EXPLORATION_NODES.md §5).
  double progress,

  /// At the discovery cap: its bar turns green.
  bool capped,
});

/// One node as the exploration screen's grid draws it
/// (design/EXPLORATION_NODES.md).
class NodeView {
  final NodeId node;

  /// Opens above the player's Exploration: drawn locked, not selectable.
  final bool locked;

  /// The Exploration level it opens at.
  final int unlockLevel;

  /// Whether it is the node the explore action works on.
  final bool selected;

  /// Every entry at the discovery cap.
  final bool fullyExplored;

  /// How far it is explored, 0..1: the mean of its entries' progress.
  final double progress;

  /// One cell per entry on its table, in authored order.
  final List<NodeEntityCell> entities;

  const NodeView({
    required this.node,
    required this.locked,
    required this.unlockLevel,
    required this.selected,
    required this.fullyExplored,
    this.progress = 0,
    required this.entities,
  });

  NodeDefinition get definition => node.definition;
}

/// One entry's row on a node's detail sheet.
class NodeEntityDetail {
  final NodeEntry entry;
  final EntityId entity;
  final bool discovered;

  /// The chance one roll off the node's table lands on it.
  final double chance;
  final int discoveries;

  /// Per minute: what each discovery adds, and what the node adds now.
  final double baseRate;
  final double rate;

  /// How many stand in the zone, and the zone's cap: the entity's one
  /// pool, shared by all its entries.
  final int standing;
  final int cap;

  const NodeEntityDetail({
    required this.entry,
    required this.entity,
    required this.discovered,
    required this.chance,
    required this.discoveries,
    required this.baseRate,
    required this.rate,
    required this.standing,
    required this.cap,
  });
}

/// Everything a node's detail sheet shows.
class NodeDetailView {
  final NodeId node;
  final int unlockLevel;
  final int defence;
  final int hp;
  final double xp;

  /// The player's chance to land an action on it, the top damage, and the
  /// entries a landed action rolls on average.
  final double hitChance;
  final int maxHit;
  final double hitsPerLanded;
  final List<NodeEntityDetail> entities;

  const NodeDetailView({
    required this.node,
    required this.unlockLevel,
    required this.defence,
    required this.hp,
    required this.xp,
    required this.hitChance,
    required this.maxHit,
    required this.hitsPerLanded,
    required this.entities,
  });
}

/// One entity type's farm across all its nodes: what the Farm section's
/// card shows.
class FarmGroupView {
  final EncounterEntity pool;
  final int nodes;

  /// The zone's rate for it: what its nodes add a minute between them.
  final double regenPerMinute;

  const FarmGroupView({
    required this.pool,
    required this.nodes,
    required this.regenPerMinute,
  });
}
