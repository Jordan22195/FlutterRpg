import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogs/zones/zones.dart';
import '../controllers/world_controller.dart';
import '../data/node_view.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import 'icon_renderer.dart';
import 'info_sheet.dart';
import 'node_tile.dart';

/// A node's details, opened by tapping its tile on the exploration screen
/// when it is already selected: its stats, the player's odds on it, and for
/// each entity on its table the chance to roll it, its discoveries, its base
/// and current rates, and how many stand in the zone. It follows the world
/// live, so an explore running underneath updates it.
Future<void> showNodeDetailSheet(
  BuildContext context, {
  required ZoneId zone,
  required NodeId node,
}) {
  return showInfoSheet<void>(
    context,
    key: ValueKey('node-detail-${node.name}'),
    title: node.definition.name,
    builder: (_) => Consumer<WorldController>(
      builder: (_, world, _) =>
          NodeDetailBody(view: world.nodeDetail(zone, node)),
    ),
  );
}

/// The sheet's body for [view].
class NodeDetailBody extends StatelessWidget {
  const NodeDetailBody({super.key, required this.view});

  final NodeDetailView view;

  static String percent(double p) {
    final v = p * 100;
    return v >= 10 || v == v.roundToDouble()
        ? '${v.round()}%'
        : '${v.toStringAsFixed(1)}%';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final muted = HearthText.rowMeta.copyWith(
      fontSize: 12,
      color: palette.textMuted,
    );
    Widget stat(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: muted),
        Text(value, style: HearthText.rowTitle),
      ],
    );
    final v = view;
    return Column(
      key: const ValueKey('node-detail-body'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 20,
          runSpacing: 8,
          children: [
            stat('Level', '${v.unlockLevel}'),
            stat('Defence', '${v.defence}'),
            stat('HP', '${v.hp}'),
            stat('XP', v.xp.round().toString()),
            stat('Hit chance', percent(v.hitChance)),
            stat('Finds per hit', v.hitsPerLanded.toStringAsFixed(2)),
          ],
        ),
        const SizedBox(height: 16),
        for (final e in v.entities) _row(context, e),
      ],
    );
  }

  Widget _row(BuildContext context, NodeEntityDetail e) {
    final palette = context.palette;
    final muted = HearthText.rowMeta.copyWith(
      fontSize: 12,
      color: palette.textMuted,
    );
    final name = e.discovered ? e.entity.definition.name : '???';
    final rate = ExploreNodeTile.perHour;
    return Padding(
      key: ValueKey('node-detail-${e.entry.key}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: 36,
            child: e.discovered
                ? IconRenderer(id: e.entity, size: 32)
                : const UnknownFind(size: 18, label: '???'),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(name, style: HearthText.rowTitle)),
                    Text(percent(e.chance), style: HearthText.rowTitle),
                  ],
                ),
                Text(
                  '${e.discoveries} / ${NodeState.discoveryCap} discoveries'
                  ' · base ${rate(e.baseRate)}'
                  ' · now ${rate(e.rate)}',
                  key: ValueKey('node-detail-discoveries-${e.entry.key}'),
                  style: muted,
                ),
                if (e.discovered)
                  Text('${e.standing} of ${e.cap} in the zone', style: muted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
