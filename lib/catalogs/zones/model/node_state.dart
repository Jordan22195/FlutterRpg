import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/zones/nodes/node_definition.dart';
import 'package:rpg/catalogs/zones/nodes/node_id.dart';

/// What a zone remembers about one of its nodes: how many times exploring
/// has rolled each entry on its table (design/EXPLORATION_NODES.md).
///
/// An entry with no discoveries is undiscovered: it adds nothing to the
/// zone. Each discovery raises that entry's rate by its base rate, so the
/// rate is always base × discoveries, up to [discoveryCap]. Two entries for one entity (two
/// copper veins) count apart, each with its own rate. Only this is saved;
/// the node's name, table and derived stats come off the catalog (`NodeId`),
/// so a tuning change reaches every save.
class NodeState {
  /// The most discoveries an entry counts (design/EXPLORATION_NODES.md §4):
  /// at it the entry's rate is its full node rate and the entry is capped.
  /// Rolls past it still land, but are not counted.
  static const int discoveryCap = 100;

  /// The share of an entry's progress uncovering it is worth (§5); the rest
  /// comes from its discoveries toward [discoveryCap].
  static const double uncoverProgress = 0.25;

  /// Discoveries by entry.
  final Map<NodeEntry, int> discoveries;

  NodeState({Map<NodeEntry, int>? discoveries})
    : discoveries = discoveries ?? <NodeEntry, int>{};

  /// A state with [counts] on each entity's first entry.
  factory NodeState.ofEntities(Map<EntityId, int> counts) => NodeState(
    discoveries: {
      for (final MapEntry(:key, :value) in counts.entries)
        NodeEntry(key): value,
    },
  );

  /// How many times [entry] has been rolled here.
  int discoveriesAt(NodeEntry entry) => discoveries[entry] ?? 0;

  /// Whether [entry] has been rolled here at least once.
  bool isFound(NodeEntry entry) => discoveriesAt(entry) > 0;

  /// Whether [entry] has reached [discoveryCap].
  bool isCapped(NodeEntry entry) => discoveriesAt(entry) >= discoveryCap;

  /// How far [entry] is explored, 0..1: [uncoverProgress] once it is
  /// found, the rest by its discoveries toward [discoveryCap].
  double progressAt(NodeEntry entry) {
    final n = discoveriesAt(entry).clamp(0, discoveryCap);
    if (n <= 0) return 0;
    return uncoverProgress + (1 - uncoverProgress) * n / discoveryCap;
  }

  /// Brings every entry down to [discoveryCap]: a save from before the cap
  /// could count more.
  void clampToCap() {
    for (final MapEntry(:key, :value) in discoveries.entries.toList()) {
      if (value > discoveryCap) discoveries[key] = discoveryCap;
    }
  }

  /// How many times any entry for [entity] has been rolled here.
  int discoveriesOf(EntityId entity) {
    var sum = 0;
    for (final MapEntry(:key, :value) in discoveries.entries) {
      if (key.entity == entity) sum += value;
    }
    return sum;
  }

  /// Whether any entry for [entity] has been rolled here.
  bool isDiscovered(EntityId entity) => discoveriesOf(entity) > 0;

  /// Every discovery on the node, summed over its entries.
  int get total => discoveries.values.fold(0, (s, n) => s + n);

  /// Folds a retired node's [other] state into this one, its successor:
  /// the discoveries on the entries this node keeps (in [keep]) added
  /// together.
  void absorb(NodeState other, Iterable<NodeEntry> keep) {
    final kept = keep.toSet();
    for (final MapEntry(:key, :value) in other.discoveries.entries) {
      if (!kept.contains(key) || value <= 0) continue;
      discoveries[key] = discoveriesAt(key) + value;
    }
    clampToCap();
  }

  Map<String, dynamic> toJson() => {
    'discoveries': {
      for (final MapEntry(:key, :value) in discoveries.entries)
        if (value > 0) key.key: value,
    },
  };

  /// Null for anything that is not a node state at all.
  ///
  /// Discoveries are saved by entry key; a save from before entries were
  /// counted apart named the entity alone, which is its first entry.
  ///
  /// A save from before discoveries ([node] given) kept a count of
  /// explorations under `surveys`, walked over the node's entities in
  /// authored order, one each, round after round. Each entity gets the
  /// explorations that landed on it as its discoveries, so what was
  /// revealed stays revealed. A found node with no explorations reveals
  /// nothing. Its old `found`, `damage` and `upgrades` are dropped.
  static NodeState? tryFromJson(Object? json, {NodeId? node}) {
    if (json is! Map) return null;
    final discoveries = <NodeEntry, int>{};
    final raw = json['discoveries'];
    if (raw is Map) {
      for (final MapEntry(:key, :value) in raw.entries) {
        final entry = key is String ? NodeEntry.parse(key) : null;
        if (entry != null && value is int && value > 0) {
          discoveries[entry] = value;
        }
      }
      return NodeState(discoveries: discoveries)..clampToCap();
    }
    final explorations = json['surveys'];
    if (node != null && explorations is int && explorations > 0) {
      discoveries.addAll(legacyDiscoveries(node, explorations));
    }
    return NodeState(discoveries: discoveries)..clampToCap();
  }

  /// What [explorations] old-style explorations of [node] come to as
  /// discoveries: they walked its distinct entities in authored order, one
  /// each, round after round, landing on each entity's first entry.
  static Map<NodeEntry, int> legacyDiscoveries(NodeId node, int explorations) {
    final fed = node.definition.entities.toSet().toList();
    if (fed.isEmpty) return const {};
    final n = fed.length;
    return {
      for (final (i, e) in fed.indexed)
        if (explorations ~/ n + (explorations % n > i ? 1 : 0) > 0)
          NodeEntry(e): explorations ~/ n + (explorations % n > i ? 1 : 0),
    };
  }
}
