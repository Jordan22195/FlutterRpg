import 'package:flutter/material.dart';

import '../catalogs/entities/entities.dart';
import '../data/skill_data.dart';
import '../utilities/image_resolver.dart';

import '../data/explore_target.dart';
import '../data/node_view.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import 'fill_bar.dart';
import 'empty_state.dart';
import 'icon_renderer.dart';
import 'place_tile.dart';
import 'progress_bars.dart';
import 'station_tile.dart';

/// The head of the Explore tab's Roads section, set like a
/// [NodeTile]'s head: a signpost, "Roads", and how many are still to find.
class RoadsHeader extends StatelessWidget {
  const RoadsHeader({super.key, required this.count});

  /// Roads out of the zone still to find.
  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      header: true,
      label: 'Roads, $count to find',
      excludeSemantics: true,
      child: Row(
        key: const ValueKey('roads-header'),
        children: [
          SizedBox.square(
            dimension: 32,
            child: Icon(
              Icons.signpost_outlined,
              size: 24,
              color: context.gameColors.exploration,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Roads',
            style: HearthText.rowTitle.copyWith(
              fontSize: 14,
              height: 1.15,
              color: palette.text,
            ),
          ),
          const Spacer(),
          CountPill(
            count: count,
            borderColor: palette.border,
            height: 20,
            fontSize: 11.5,
          ),
        ],
      ),
    );
  }
}

/// One of a zone's nodes on the Explore tab, as a card
/// (design/EXPLORATION_NODES.md): its name and the Exploration level it
/// opens at, over one chip per entity it feeds — the entity's sprite and
/// what the node adds of it a minute.
///
/// - found: the entities' art in full;
/// - a rumour: the entities as silhouettes, with their rates, and the HP
///   between you and the node;
/// - locked: dimmed on a dashed border, its level in the exploration
///   colour, its entities as silhouettes with no rate; it can't be tapped
///   until then.
///
/// The node the next explore swings at is ringed in gold, with its HP bar
/// along the foot: a rumour's to find it, a found node's to stock the next
/// one. Every tap opens the node's explore encounter.
class NodeTile extends StatelessWidget {
  const NodeTile({
    super.key,
    required this.view,
    this.active = false,
    this.onTap,
    this.onLongPress,
  });

  final NodeView view;

  /// Exploring this node is the action running.
  final bool active;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  static const double spriteSize = 28;
  static const double _radius = 12;

  /// A rate a minute, to a tenth below 10.
  static String rate(double perMinute) => perMinute >= 10
      ? perMinute.round().toString()
      : perMinute.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final gold = context.gameColors.exploration;
    final v = view;
    final target = v.target;
    final current = v.isCurrentTarget && target != null;
    final found = v.kind == NodeTileKind.found;
    final locked = v.kind == NodeTileKind.locked;
    final rumour = v.kind == NodeTileKind.rumour;
    if (v.kind == NodeTileKind.hidden) return const SizedBox.shrink();

    final metaStyle = HearthText.rowMeta.copyWith(
      fontSize: 12,
      height: 1.15,
      fontWeight: FontWeight.w700,
      color: palette.textMuted,
    );

    final name = Text(
      v.definition.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      // its name is known before it is found; only a locked one is faded
      style: HearthText.rowTitle.copyWith(
        fontSize: 15,
        height: 1.15,
        color: locked ? palette.textMuted : palette.text,
      ),
    );

    // the Exploration level it opens at: the skill's icon and the number,
    // on the exploration colour while it is still out of reach
    final level = Container(
      key: const ValueKey('node-tile-level'),
      padding: const EdgeInsets.fromLTRB(4, 2, 7, 2),
      decoration: BoxDecoration(
        color: locked ? gold : palette.track,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const IconRenderer(id: SkillId.EXPLORATION, size: 14),
          const SizedBox(width: 3),
          Text(
            '${v.unlockLevel}',
            style: metaStyle.copyWith(color: locked ? palette.bg : null),
          ),
        ],
      ),
    );

    final chips = Wrap(
      key: const ValueKey('node-tile-rates'),
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final r in v.rates)
          _RateChip(
            key: ValueKey('node-rate-${r.entity.name}'),
            entity: r.entity,
            // what it adds is only known once it is in reach
            label: locked ? '?' : rate(r.perMinute),
            silhouette: !found,
          ),
      ],
    );

    final Widget? footBar = active
        ? const ActiveProgressBar(key: ValueKey('node-tile-progress'))
        : current
        ? FillBar(
            value: target.maxHp <= 0 ? 0 : target.remaining / target.maxHp,
            height: 4,
            borderRadius: 2,
            backgroundColor: palette.track,
            foregroundColor: gold,
          )
        : null;

    final side = active
        ? BorderSide(color: palette.accent, width: 2)
        : current
        ? BorderSide(color: gold, width: 2)
        : locked
        ? BorderSide.none
        : BorderSide(color: palette.borderStrong);

    Widget tile = Material(
      color: locked ? palette.surfaceSunken : palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_radius),
        side: side,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (locked) ...[
                        Icon(
                          Icons.lock_outline,
                          key: const ValueKey('node-lock'),
                          size: 14,
                          color: palette.textMuted,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(child: name),
                      if (rumour && target != null) ...[
                        Text('${target.remaining} HP', style: metaStyle),
                        const SizedBox(width: 8),
                      ],
                      level,
                    ],
                  ),
                  if (v.rates.isNotEmpty) ...[const SizedBox(height: 8), chips],
                ],
              ),
            ),
            if (footBar != null)
              Positioned(left: 12, right: 12, bottom: 3, child: footBar),
          ],
        ),
      ),
    );
    if (locked) {
      tile = CustomPaint(
        foregroundPainter: DashedBorderPainter(
          color: palette.borderStrong,
          radius: _radius,
        ),
        child: tile,
      );
    }

    final rates = [
      for (final r in v.rates)
        found
            ? '${r.entity.definition.name} ${rate(r.perMinute)} a minute'
            : locked
            ? null
            : '${rate(r.perMinute)} a minute',
    ].whereType<String>();
    final spoken = switch (v.kind) {
      NodeTileKind.found => [
        v.definition.name,
        '${v.stock} of ${v.cap}',
        if (current) 'stocking it now',
      ],
      NodeTileKind.rumour => [
        v.definition.name,
        'undiscovered',
        if (target != null) '${target.remaining} HP',
        v.definition.hint ?? '',
        if (current) 'exploring it now',
      ],
      _ => [
        v.definition.name,
        'undiscovered, opens at Exploration ${v.unlockLevel}',
      ],
    };
    return Semantics(
      button: onTap != null,
      label: [
        ...spoken.where((s) => s.isNotEmpty),
        if (!locked) 'Exploration ${v.unlockLevel}',
        ...rates,
        if (active) 'active',
      ].join(', '),
      excludeSemantics: true,
      child: KeyedSubtree(
        key: ValueKey(
          locked ? 'node-locked-${v.node.name}' : 'node-${v.node.name}',
        ),
        child: locked ? Opacity(opacity: 0.6, child: tile) : tile,
      ),
    );
  }
}

/// One entity on a [NodeTile]: its sprite and what the node adds of it a
/// minute. A silhouette until the node is found.
class _RateChip extends StatelessWidget {
  const _RateChip({
    super.key,
    required this.entity,
    required this.label,
    required this.silhouette,
  });

  final EntityId entity;
  final String label;
  final bool silhouette;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    const size = NodeTile.spriteSize;
    final image = EnumImageProviderLookup.resolveDynamic(entity);
    final fallback = Center(child: IconRenderer(id: entity, size: 20));
    Widget sprite = SizedBox.square(
      dimension: size,
      child: image == null
          ? fallback
          : Image(
              image: image,
              fit: BoxFit.contain,
              // pixel art: smoothing would blur it
              filterQuality: FilterQuality.none,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
    if (silhouette) {
      sprite = Opacity(
        opacity: 0.5,
        child: ColorFiltered(
          colorFilter: const ColorFilter.mode(
            Color(0xFF000000),
            BlendMode.srcIn,
          ),
          child: sprite,
        ),
      );
    }
    final style = HearthText.rowMeta.copyWith(
      fontSize: 13,
      height: 1.15,
      fontWeight: FontWeight.w700,
      color: palette.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(2, 2, 8, 2),
      decoration: BoxDecoration(
        color: palette.surfaceSunken,
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          sprite,
          const SizedBox(width: 5),
          Text.rich(
            TextSpan(
              text: label,
              children: [
                TextSpan(
                  text: '/min',
                  style: style.copyWith(
                    color: palette.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            style: silhouette
                ? style.copyWith(color: palette.textMuted)
                : style,
          ),
        ],
      ),
    );
  }
}

/// A road out of the zone not yet found, as an explore target: a signpost
/// on a striped border, and the HP to find it.
/// Roads jump the weakest-first queue.
class PathTargetTile extends StatelessWidget {
  const PathTargetTile({
    super.key,
    required this.target,
    this.current = false,
    this.onTap,
  });

  final ExploreTarget target;
  final bool current;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final gold = context.gameColors.exploration;
    return Semantics(
      button: true,
      label: [
        'Undiscovered road, ${target.remaining} HP, explored first',
        if (current) 'exploring it now',
      ].join(', '),
      excludeSemantics: true,
      child: Container(
        key: ValueKey('path-target-${target.path!.name}'),
        height: StationTile.height,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment(-0.6, -0.4),
            colors: [GameColors.bossFrame, GameColors.bossFrameOuter],
            stops: [0.5, 0.5],
            tileMode: TileMode.repeated,
          ),
        ),
        child: Material(
          color: palette.surface,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: StationTile.spriteSize,
                        child: Icon(
                          Icons.signpost_outlined,
                          size: 28,
                          color: gold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'A road out',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: HearthText.rowTitle.copyWith(
                                fontSize: 14,
                                height: 1.15,
                                color: GameColors.bossLabel,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${target.remaining} HP · first',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: HearthText.rowMeta.copyWith(
                                fontSize: 11,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (current)
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 2,
                    child: FillBar(
                      value: target.maxHp <= 0
                          ? 0
                          : target.remaining / target.maxHp,
                      height: 4,
                      borderRadius: 2,
                      backgroundColor: palette.track,
                      foregroundColor: gold,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The zone's hidden nodes, as one slot: something else hides here, with
/// no hint at what.
class HiddenNodesTile extends StatelessWidget {
  const HiddenNodesTile({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: count == 1
          ? 'One more place hides here'
          : '$count more places hide here',
      excludeSemantics: true,
      child: CustomPaint(
        key: const ValueKey('hidden-nodes-tile'),
        painter: _Dashes(color: palette.border),
        child: SizedBox(
          height: StationTile.height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Icon(Icons.help_outline, size: 22, color: palette.chevron),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    count == 1
                        ? 'Something else hides here'
                        : '$count more hide here',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: HearthText.rowMeta.copyWith(
                      fontSize: 11,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: palette.chevron,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dashes extends CustomPainter {
  _Dashes({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      );
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
