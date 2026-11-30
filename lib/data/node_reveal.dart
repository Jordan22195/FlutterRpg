import 'dart:math';

import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';
import '../services/node_service.dart';
import 'explore_target.dart';
import 'node_view.dart';

/// What finding a node or road did, as its reveal plays it
/// (design/NODE_REVEAL.md, option A2): the herd that shatters on the stage,
/// the ribbon over it and the tally under it.
///
/// It is built the moment the find lands, so the "before" side of each
/// farm line is the farm as it stood just before this node joined it.
class NodeReveal {
  const NodeReveal({
    required this.kind,
    required this.name,
    required this.ribbon,
    required this.herd,
    required this.farms,
    required this.bonusXp,
    this.node,
    this.path,
    this.secret = false,
  });

  final NodeRevealKind kind;

  /// The node's name, or the zone the road leads to.
  final String name;

  /// "DISCOVERED", "NEW FARM", "SECRET FOUND", "DUNGEON FOUND", "NEW ZONE".
  final String ribbon;

  /// The small images that shatter one by one, left to right: the entities
  /// the node feeds, cycled across the herd. Empty for a road, which stands
  /// as signposts.
  final List<EntityId> herd;

  /// One line per entity the node feeds: its farm before and after.
  final List<NodeRevealFarm> farms;

  /// The defeat's lump of Exploration xp.
  final double bonusXp;

  final NodeId? node;
  final ZoneId? path;

  /// A hidden node, one with no rumour: its herd starts as "?" glyphs and
  /// every pop throws gold.
  final bool secret;

  /// How many images stand on the stage: more for a bigger find.
  int get count => switch (kind) {
    NodeRevealKind.dungeon => 1,
    NodeRevealKind.road => 3,
    NodeRevealKind.node => 4,
    NodeRevealKind.newFarm || NodeRevealKind.secret => 5,
  };

  /// The reveal for [event], read off the zone's farms as they stand now
  /// that the find has landed. Null for an event that finds nothing.
  static NodeReveal? fromEvent(
    NodeEvent event, {
    required List<FarmGroupView> farmsAfter,
    NodeService? nodes,
  }) {
    final service = nodes ?? NodeService();
    final path = event.path;
    if (event.kind == ExploreTargetKind.path && path != null) {
      return NodeReveal(
        kind: NodeRevealKind.road,
        name: path.definition.name,
        ribbon: 'NEW ZONE',
        herd: const [],
        farms: const [],
        bonusXp: event.bonusXp,
        path: path,
      );
    }
    final node = event.node;
    if (node == null) return null;
    final def = node.definition;
    if (NodeService.isDungeon(node)) {
      return NodeReveal(
        kind: NodeRevealKind.dungeon,
        name: def.name,
        ribbon: 'DUNGEON FOUND',
        herd: def.entities.take(1).toList(),
        farms: const [],
        bonusXp: event.bonusXp,
        node: node,
      );
    }
    final farms = <NodeRevealFarm>[];
    for (final entity in service.fedBy(node)) {
      FarmGroupView? after;
      for (final f in farmsAfter) {
        if (f.pool.id == entity) after = f;
      }
      final rateAfter = after?.regenPerMinute ?? service.rateOf(node, entity);
      final nodesAfter = max(1, after?.nodes ?? 1);
      farms.add(
        NodeRevealFarm(
          entity: entity,
          nodesBefore: nodesAfter - 1,
          nodesAfter: nodesAfter,
          perMinuteBefore: max(0, rateAfter - service.rateOf(node, entity)),
          perMinuteAfter: rateAfter,
        ),
      );
    }
    final kind = def.hidden
        ? NodeRevealKind.secret
        : farms.any((f) => f.isNew)
        ? NodeRevealKind.newFarm
        : NodeRevealKind.node;
    return NodeReveal(
      kind: kind,
      name: def.name,
      ribbon: switch (kind) {
        NodeRevealKind.secret => 'SECRET FOUND',
        NodeRevealKind.newFarm => 'NEW FARM',
        _ => 'DISCOVERED',
      },
      herd: def.entities.toList(),
      farms: farms,
      bonusXp: event.bonusXp,
      node: node,
      secret: def.hidden,
    );
  }

  /// The entity drawn in herd slot [i]: the node's entities in turn.
  EntityId? herdAt(int i) => herd.isEmpty ? null : herd[i % herd.length];
}

enum NodeRevealKind { node, newFarm, secret, dungeon, road }

/// One farm's line on the tally: how many nodes feed it and what they grow
/// a minute, before the find and after.
class NodeRevealFarm {
  const NodeRevealFarm({
    required this.entity,
    required this.nodesBefore,
    required this.nodesAfter,
    required this.perMinuteBefore,
    required this.perMinuteAfter,
  });

  final EntityId entity;
  final int nodesBefore;
  final int nodesAfter;
  final double perMinuteBefore;
  final double perMinuteAfter;

  /// The find opened this farm: nothing fed it before.
  bool get isNew => nodesBefore <= 0;

  /// "1 → 2 nodes · 0.8 → 1.6/min", or "Unlocked · 0.8/min".
  String get line => isNew
      ? 'Unlocked · ${_rate(perMinuteAfter)}/min'
      : '$nodesBefore → $nodesAfter nodes · '
            '${_rate(perMinuteBefore)} → ${_rate(perMinuteAfter)}/min';

  static String _rate(double perMinute) => perMinute >= 10
      ? perMinute.round().toString()
      : perMinute.toStringAsFixed(1);
}

/// When each beat of a reveal lands, in milliseconds from the blow. All
/// placeholder timings (design/NODE_REVEAL.md, A2).
class NodeRevealTimeline {
  NodeRevealTimeline(this.reveal);

  final NodeReveal reveal;

  /// The stage holds still a beat after the blow before the flash.
  static const int hold = 90;

  /// The flash and jolt after the hold.
  static const int flash = 120;

  /// The first image pops this long after the blow.
  static const int firstPop = 230;

  /// The beat between one image popping and the next.
  static const int popStep = 170;

  /// How long one image takes to settle after it pops.
  static const int popTime = 260;

  /// The name locks one letter per this.
  static const int perLetter = 40;

  /// The beat between the last pop and the name starting to lock.
  static const int nameDelay = 300;

  /// Between the ribbon landing and the tally's first row.
  static const int tallyDelay = 300;

  /// Between one tally row and the next.
  static const int rowStep = 180;

  /// How long a tally row takes to pop in.
  static const int rowTime = 480;

  /// How long the rays linger once the tally is in, fading.
  static const int linger = 900;

  int popAt(int i) => firstPop + i * popStep;
  int get lastPop => popAt(reveal.count - 1);
  int get nameStart => lastPop + nameDelay;
  int get nameDone => nameStart + reveal.name.length * perLetter;
  int get ribbonAt => nameDone;
  int get tallyAt => ribbonAt + tallyDelay;

  /// Farm lines (or a road's or entrance's one line), then the xp line.
  int get rows =>
      reveal.farms.length +
      (reveal.kind == NodeRevealKind.road ||
              reveal.kind == NodeRevealKind.dungeon
          ? 1
          : 0) +
      1;
  int rowAt(int i) => tallyAt + i * rowStep;
  int get total => rowAt(rows - 1) + rowTime + linger;

  Duration get duration => Duration(milliseconds: total);
}
