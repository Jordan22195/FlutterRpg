import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/services/node_service.dart';

/// Discovers every entity on [node] in [zone] up to [times] times, as
/// exploring would: each discovery raises its rate and stands a minute of
/// it at once. [times] at [NodeService.discoveriesToFullRate] puts the node
/// at its full rate.
void exploreNodeFully(
  Zone zone,
  WorldData world,
  NodeId node, {
  NodeService? nodes,
  DateTime? now,
  int times = 1,
}) {
  final service = nodes ?? NodeService();
  final at = now ?? DateTime.now();
  service.settle(zone, at);
  for (final e in NodeService.entitiesOf(node)) {
    while ((zone.nodes[node]?.discoveriesOf(e) ?? 0) < times) {
      service.discover(zone, world, node, e, at);
    }
  }
}

/// The first explorable node in [zone] with [entity] on its table, and
/// [exploreNodeFully] on it.
NodeId exploreNodeOf(
  Zone zone,
  WorldData world,
  EntityId entity, {
  NodeService? nodes,
  int times = 1,
}) {
  final node = NodeService.explorable(
    zone.id,
  ).firstWhere((n) => NodeService.entitiesOf(n).contains(entity));
  exploreNodeFully(zone, world, node, nodes: nodes, times: times);
  return node;
}

/// A state with every entity on [node] discovered [times] times.
NodeState fullyExploredState(NodeId node, {int times = 1}) => NodeState(
  discoveries: {for (final e in NodeService.entitiesOf(node)) e: times},
);
