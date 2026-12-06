import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';

/// One entry on a node's drop table: [entity], rolled at a weight of
/// [scale] against the node's other entries. Each time it is rolled, the
/// node's rate for it rises by its base rate, the entity's derived rate
/// times [scale].
class NodeRate {
  final EntityId entity;

  /// The entry's weight on the node's table, and the multiplier on the
  /// entity's derived base rate: an area that should hold more (or less)
  /// of this entity than its default.
  final double scale;

  const NodeRate(this.entity, {this.scale = 1});
}

/// One named area of a zone — North Pasture, Grain Loft, Fieldstone
/// Quarry. See design/EXPLORATION_NODES.md.
///
/// A node is a drop table of entities ([rates]). Exploring it is one action
/// that misses or rolls entries off the table, as fishing rolls a spot's
/// catches; each roll raises the node's rate for that entity. The zone's
/// farm pool for an entity grows at the total over its nodes.
///
/// Authors write where it is, what is on its table and what it is called.
/// Its defence, hitpoints and xp are derived (`NodeService`) unless set
/// here, so a tuning pass never has to touch every node.
class NodeDefinition {
  /// The zone the area is part of.
  final ZoneId zone;

  final String name;

  /// The entities it adds regen to, one or more. A dungeon entrance is a
  /// node too: its one entry is the entrance, found once, with no rate.
  final List<NodeRate> rates;

  /// What its rumour says before it is found ("tracks lead north"). Null
  /// falls back to a line for the entity's kind.
  final String? hint;

  /// Shows no rumour at all until it is found: the zone just says something
  /// else hides here.
  final bool hidden;

  /// The Exploration level it opens at: below it the node can't be explored
  /// for, and its tile is locked. Its own, not its entities', so two areas
  /// of the same thing can open at different levels.
  final int unlockLevel;

  /// Overrides the derived defence an explore rolls against: the node's
  /// level, by default.
  final int? defence;

  /// Overrides the derived hitpoints: the damage one roll off the table
  /// costs. By default an on-level bare-handed max hit.
  final int? hp;

  /// Overrides the derived Exploration xp a successful action pays.
  final double? xp;

  const NodeDefinition(
    this.zone,
    this.name, {
    required this.rates,
    this.hint,
    this.hidden = false,
    required this.unlockLevel,
    this.defence,
    this.hp,
    this.xp,
  });

  /// Every entity on its table, in authored order; a duplicate entry
  /// shows twice.
  Iterable<EntityId> get entities => rates.map((r) => r.entity);

  /// Its first entity: the one its art and rumour are drawn from.
  EntityId get entity => rates.first.entity;

  /// Whether [id] is on its table.
  bool feeds(EntityId id) => rates.any((r) => r.entity == id);
}
