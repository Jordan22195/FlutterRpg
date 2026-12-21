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
  final target = times.clamp(0, NodeState.discoveryCap);
  for (final e in NodeService.entriesOf(node)) {
    while ((zone.nodes[node]?.discoveriesAt(e) ?? 0) < target) {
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

/// A state with every entry on [node] discovered [times] times.
NodeState fullyExploredState(NodeId node, {int times = 1}) => NodeState(
  discoveries: {for (final e in NodeService.entriesOf(node)) e: times},
);

/// Caps [zone]'s explorable nodes in catalog order, then tops up the next
/// one's entries, until [NodeService.zonePercent] reaches [percent]. Leaves
/// the zone no further on than it must.
void exploreZoneTo(Zone zone, int percent) {
  for (final n in NodeService.explorable(zone.id)) {
    if (NodeService.zonePercent(zone) >= percent) return;
    final state = zone.nodes.putIfAbsent(n, NodeState.new);
    for (final e in NodeService.entriesOf(n)) {
      while (!state.isCapped(e)) {
        if (NodeService.zonePercent(zone) >= percent) return;
        state.discoveries[e] = state.discoveriesAt(e) + 1;
      }
    }
  }
}
