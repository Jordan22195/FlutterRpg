import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';

/// What an explore can be spent on (design/EXPLORATION_NODES.md §6).
enum ExploreTargetKind {
  /// An undiscovered node: defeating it is the node's first exploration,
  /// which finds it and reveals its first entity.
  discover,

  /// A road out of the zone: defeating it opens the road.
  path,

  /// A found node, explored again: defeating it reveals or raises the next
  /// of its entities. It can be explored forever.
  explore,
}

/// One target in a zone's explore pool, with its hitpoints and defence as
/// the player would fight it now. Built fresh each time it is asked for:
/// the only state behind it is the damage the zone has saved toward it.
class ExploreTarget {
  final ExploreTargetKind kind;

  /// The node it finds or explores; null for a path.
  final NodeId? node;

  /// Where a path leads; null for a node.
  final ZoneId? path;

  final int maxHp;

  /// Damage already dealt toward it: for [ExploreTargetKind.explore], toward
  /// the next exploration.
  final int damage;
  final int defence;

  /// Paths jump the weakest-first queue.
  final bool priority;

  const ExploreTarget({
    required this.kind,
    this.node,
    this.path,
    required this.maxHp,
    required this.damage,
    required this.defence,
    this.priority = false,
  });

  int get remaining => maxHp - damage < 0 ? 0 : maxHp - damage;

  /// How a save names it, for [Zone.pickedTarget].
  String get key => node != null ? 'node:${node!.name}' : 'path:${path!.name}';

  /// What finding or raising it farms; null for a path.
  EntityId? get entity => node?.definition.entity;

  /// The name the player sees once it is found.
  String get name =>
      node?.definition.name ?? 'Road to ${path?.definition.name ?? ''}';
}

/// An upgrade an exploration rolled: one of the node's rates, grown by [bonus]
/// of its base, at [rarity].
class RateUpgrade {
  final EntityId entity;
  final Rarity rarity;
  final double bonus;

  const RateUpgrade({
    required this.entity,
    required this.rarity,
    required this.bonus,
  });
}

/// Something an explore defeated.
class NodeEvent {
  final ExploreTargetKind kind;
  final NodeId? node;
  final ZoneId? path;

  /// Exploration xp the defeat paid on top of the explore's own.
  final double bonusXp;

  /// What an exploration upgraded; null when it rolled no upgrade, and for any
  /// other defeat.
  final RateUpgrade? upgrade;

  /// Whether this exploration filled the node's progress bar, levelling it up.
  final bool levelUp;

  /// The entities this exploration revealed on the node, now growing in the
  /// zone.
  final List<EntityId> unlocked;

  const NodeEvent({
    required this.kind,
    this.node,
    this.path,
    this.bonusXp = 0,
    this.upgrade,
    this.levelUp = false,
    this.unlocked = const [],
  });

  String get name =>
      node?.definition.name ?? 'Road to ${path?.definition.name ?? ''}';
}
