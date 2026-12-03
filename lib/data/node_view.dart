import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';
import 'explore_target.dart';

/// How a node reads on the Explore tab.
enum NodeTileKind {
  /// Found: its name, stock and regen.
  found,

  /// Not found yet, shown as a rumour: its entity's silhouette and its HP.
  rumour,

  /// Not found and not shown: the zone just says something hides here.
  hidden,

  /// Its entity opens above the player's Exploration.
  locked,
}

/// One node as the Explore tab draws it.
class NodeView {
  final NodeId node;
  final NodeTileKind kind;

  /// A node holds nothing itself. Once found, these read the zone's farm
  /// pool for the node's first entity (the one it is drawn as): what
  /// stands, and the cap of a day's growth at the zone's rate.
  final int stock;
  final int cap;

  /// How far that pool is to its next one, 0..1; null when full or not
  /// found.
  final double? regenProgress;

  /// When the next one grows; null when full or not found.
  final DateTime? nextRegenAt;

  /// The explore target on it — its discovery — while it is still to find;
  /// null once found.
  final ExploreTarget? target;

  /// Whether the next explore swings at it.
  final bool isCurrentTarget;

  /// The Exploration level it opens at.
  final int unlockLevel;

  /// Whether it is locked on the zone's other nodes rather than on
  /// [unlockLevel]: a dungeon entrance waits until every other node in its
  /// zone is fully explored ([NodeService.awaitsOtherNodes]).
  final bool awaitsOtherNodes;

  /// What it adds to the zone's rates a minute once found, across its
  /// entities.
  final double regenPerMinute;

  /// What it adds a minute for each entity it feeds, in authored order:
  /// one chip each on its card. Empty for a dungeon entrance.
  final List<NodeEntityRate> rates;

  /// How full its progress bar is toward its next level, 0..1, once
  /// found: each exploration fills a step. Null while not found, and for a
  /// dungeon entrance.
  final double? progress;

  /// Its node level: 1 once found, up one for each full bar.
  final int nodeLevel;

  const NodeView({
    required this.node,
    required this.kind,
    this.stock = 0,
    this.cap = 0,
    this.regenProgress,
    this.nextRegenAt,
    this.target,
    this.isCurrentTarget = false,
    this.unlockLevel = 0,
    this.awaitsOtherNodes = false,
    this.regenPerMinute = 0,
    this.rates = const [],
    this.progress,
    this.nodeLevel = 1,
  });

  NodeDefinition get definition => node.definition;
  EntityId get entity => node.definition.entity;
}

/// One entity a node feeds, what the node adds of it a minute, and
/// whether this node's bar has unlocked it ([known]: drawn in full rather
/// than as a "?").
typedef NodeEntityRate = ({EntityId entity, double perMinute, bool known});

/// One entity type's farm across all its found nodes: what the Farm
/// section's card shows.
class FarmGroupView {
  final EncounterEntity pool;
  final int nodes;

  /// The zone's rate for it: what its found nodes add a minute between
  /// them.
  final double regenPerMinute;

  const FarmGroupView({
    required this.pool,
    required this.nodes,
    required this.regenPerMinute,
  });
}

/// One of a node's rates as its encounter screen shows it: what the node
/// adds for [entity], its upgrades and the rarity they read as, and the
/// zone's pool it feeds.
class NodeRateView {
  final EntityId entity;

  /// Whether this node's bar has unlocked [entity]: one still locked here
  /// is shown as a "?" with no name, wherever else it has been seen.
  final bool known;

  /// What the node adds a minute for it now, upgrades included.
  final double rate;

  /// What it adds before upgrades.
  final double baseRate;

  /// Upgrades summed, as a share of [baseRate] (0.12 is +12%).
  final double bonus;
  final int upgrades;
  final Rarity rarity;

  /// The zone's rate for [entity] now, and what it would be with this node
  /// found (the same once it is).
  final double zoneRate;
  final double zoneRateIfFound;

  /// The zone's pool of it, and its cap.
  final int standing;
  final int cap;

  /// Whether the node's progress bar has unlocked it, so the node adds it.
  final bool unlocked;

  /// The share of the node's first bar that unlocks it, 0..1 (0 on the
  /// find).
  final double unlockAt;

  const NodeRateView({
    required this.entity,
    required this.known,
    required this.rate,
    required this.baseRate,
    required this.bonus,
    required this.upgrades,
    required this.rarity,
    required this.zoneRate,
    required this.zoneRateIfFound,
    required this.standing,
    required this.cap,
    this.unlocked = true,
    this.unlockAt = 0,
  });

  /// Nothing in the zone grows it yet.
  bool get isNew => zoneRate <= 0;
}
