import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/zones/nodes/node_id.dart';

/// What a zone remembers about one of its nodes: how many times exploring
/// has rolled each of its entities (design/EXPLORATION_NODES.md).
///
/// An entity with no discoveries is undiscovered: it adds nothing to the
/// zone. Each discovery raises the node's rate for it by its base rate, so
/// the rate is always base × discoveries. Only this is saved; the node's
/// name, table and derived stats come off the catalog (`NodeId`), so a
/// tuning change reaches every save.
class NodeState {
  /// Discoveries by entity. A duplicate entry in the node's table shares
  /// its entity's count.
  final Map<EntityId, int> discoveries;

  NodeState({Map<EntityId, int>? discoveries})
    : discoveries = discoveries ?? <EntityId, int>{};

  /// How many times [entity] has been rolled here.
  int discoveriesOf(EntityId entity) => discoveries[entity] ?? 0;

  /// Whether [entity] has been rolled here at least once.
  bool isDiscovered(EntityId entity) => discoveriesOf(entity) > 0;

  /// Every discovery on the node, summed over its entities.
  int get total => discoveries.values.fold(0, (s, n) => s + n);

  /// Folds a retired node's [other] state into this one, its successor:
  /// the discoveries on the entities this node keeps (in [keep]) added
  /// together.
  void absorb(NodeState other, Iterable<EntityId> keep) {
    final kept = keep.toSet();
    for (final MapEntry(:key, :value) in other.discoveries.entries) {
      if (!kept.contains(key) || value <= 0) continue;
      discoveries[key] = discoveriesOf(key) + value;
    }
  }

  Map<String, dynamic> toJson() => {
    'discoveries': {
      for (final MapEntry(:key, :value) in discoveries.entries)
        if (value > 0) key.name: value,
    },
  };

  /// Null for anything that is not a node state at all.
  ///
  /// A save from before discoveries ([node] given) kept a count of
  /// explorations under `surveys`, walked over the node's entities in
  /// authored order, one each, round after round. Each entity gets the
  /// explorations that landed on it as its discoveries, so what was
  /// revealed stays revealed. A found node with no explorations reveals
  /// nothing. Its old `found`, `damage` and `upgrades` are dropped.
  static NodeState? tryFromJson(Object? json, {NodeId? node}) {
    if (json is! Map) return null;
    final discoveries = <EntityId, int>{};
    final raw = json['discoveries'];
    if (raw is Map) {
      final byName = EntityId.values.asNameMap();
      for (final MapEntry(:key, :value) in raw.entries) {
        final entity = key is String ? byName[key] : null;
        if (entity != null && value is int && value > 0) {
          discoveries[entity] = value;
        }
      }
      return NodeState(discoveries: discoveries);
    }
    final explorations = json['surveys'];
    if (node != null && explorations is int && explorations > 0) {
      discoveries.addAll(legacyDiscoveries(node, explorations));
    }
    return NodeState(discoveries: discoveries);
  }

  /// What [explorations] old-style explorations of [node] come to as
  /// discoveries: they walked its distinct entities in authored order, one
  /// each, round after round.
  static Map<EntityId, int> legacyDiscoveries(NodeId node, int explorations) {
    final fed = node.definition.entities.toSet().toList();
    if (fed.isEmpty) return const {};
    final n = fed.length;
    return {
      for (final (i, e) in fed.indexed)
        if (explorations ~/ n + (explorations % n > i ? 1 : 0) > 0)
          e: explorations ~/ n + (explorations % n > i ? 1 : 0),
    };
  }
}
