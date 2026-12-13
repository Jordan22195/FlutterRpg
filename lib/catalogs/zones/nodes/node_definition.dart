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

/// One entry on a node's table, as exploring counts it: [entity], and
/// which of the node's entries for it this is ([ordinal], from 1). Each
/// entry keeps its own discoveries and rate, so a node can hold two copper
/// veins side by side; every entry for an entity still feeds the zone's one
/// farm pool for it.
///
/// [key] is the save format: the first entry for an entity is the entity's
/// own name, so saves from before entries were counted apart load onto it,
/// and later ones add `#2`, `#3`.
class NodeEntry {
  final EntityId entity;
  final int ordinal;

  const NodeEntry(this.entity, [this.ordinal = 1]);

  String get key => ordinal == 1 ? entity.name : '${entity.name}#$ordinal';

  /// The entry a saved [key] names, or null when its entity is gone.
  static NodeEntry? parse(String key) {
    final hash = key.indexOf('#');
    final name = hash < 0 ? key : key.substring(0, hash);
    final ordinal = hash < 0 ? 1 : int.tryParse(key.substring(hash + 1));
    final entity = EntityId.values.asNameMap()[name];
    if (entity == null || ordinal == null || ordinal < 1) return null;
    return NodeEntry(entity, ordinal);
  }

  @override
  bool operator ==(Object other) =>
      other is NodeEntry && other.entity == entity && other.ordinal == ordinal;

  @override
  int get hashCode => Object.hash(entity, ordinal);

  @override
  String toString() => key;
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

  /// Every entry on its table in authored order, each with its row: a
  /// second row for an entity is that entity's entry #2.
  List<({NodeEntry entry, NodeRate rate})> get entryRates {
    final seen = <EntityId, int>{};
    return [
      for (final r in rates)
        (
          entry: NodeEntry(
            r.entity,
            seen[r.entity] = (seen[r.entity] ?? 0) + 1,
          ),
          rate: r,
        ),
    ];
  }

  /// Every entry on its table, in authored order.
  List<NodeEntry> get entries => [for (final e in entryRates) e.entry];

  /// Its first entity: the one its art and rumour are drawn from.
  EntityId get entity => rates.first.entity;

  /// Whether [id] is on its table.
  bool feeds(EntityId id) => rates.any((r) => r.entity == id);
}
