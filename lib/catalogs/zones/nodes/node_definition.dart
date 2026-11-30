import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/zones/zone_id.dart';

/// One entity a node speeds up: once the node is found, the zone grows
/// [entity] faster by the node's derived rate for it, times [scale].
class NodeRate {
  final EntityId entity;

  /// Multiplies the derived rate, for an area that should add more (or
  /// less) of this entity than its default.
  final double scale;

  const NodeRate(this.entity, {this.scale = 1});
}

/// One named area of a zone — North Pasture, Grain Loft, Fieldstone
/// Quarry. See design/EXPLORATION_NODES.md.
///
/// A node holds nothing itself: it is a set of regen rates. Finding it adds
/// each of its [rates] to the zone's rate for that entity, and the zone's
/// farm pool for the entity grows at the total of its found nodes.
///
/// Authors write only where it is, what it speeds up and what it is
/// called. Its hitpoints, defence and rates are derived from the zone's
/// level and the entities' own stats (`NodeService`), so a tuning pass
/// never has to touch every node.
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

  const NodeDefinition(
    this.zone,
    this.name, {
    required this.rates,
    this.hint,
    this.hidden = false,
    required this.unlockLevel,
  });

  /// Every entity it adds regen to, in authored order.
  Iterable<EntityId> get entities => rates.map((r) => r.entity);

  /// Its first entity: the one its art and rumour are drawn from.
  EntityId get entity => rates.first.entity;

  /// Whether it adds regen to [id].
  bool feeds(EntityId id) => rates.any((r) => r.entity == id);
}
