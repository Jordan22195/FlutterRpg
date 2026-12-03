import 'package:flutter/material.dart';

import '../catalogs/entities/entities.dart';
import '../utilities/image_resolver.dart';

import '../data/node_view.dart';
import '../services/node_service.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import 'exploration_style.dart';
import 'fill_bar.dart';
import 'icon_renderer.dart';
import 'station_tile.dart';

/// One of a zone's nodes on the Explore tab, as an art tile laid two to a
/// row by [NodeTileGrid] (design/EXPLORATION_NODES.md): a lit patch of
/// ground with the node's finds standing on it as sprites, its level (and
/// a star with its node level once it has levelled up) as chips on the
/// scene, and its name over a line of progress below.
///
/// - found: each find in full art once this node's bar has unlocked it, a
///   "?" while still to unlock, whatever has been seen elsewhere; a
///   progress bar of its explorations toward the next level, one a step, and
///   the percentage;
/// - a rumour: every find a "?" ("Contents unknown"), since its bar has
///   unlocked nothing yet;
/// - locked: a fainter tile, every find a "?", a lock and the
///   Exploration level it wants; it can't be tapped until then.
///
/// Gather rates aren't shown here: they live on the Entities tab and the
/// node's own screen. The node being explored is ringed and badged in
/// the zone's active colour; the one the next explore swings at wears a
/// fainter ring of it.
/// Every tap opens the node's explore encounter.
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

  static const double sceneHeight = 92;

  /// A rate a minute, to a tenth below 10.
  static String rate(double perMinute) => perMinute >= 10
      ? perMinute.round().toString()
      : perMinute.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    final v = view;
    if (v.kind == NodeTileKind.hidden) return const SizedBox.shrink();
    final target = v.target;
    final current = v.isCurrentTarget && target != null;
    final found = v.kind == NodeTileKind.found;
    final locked = v.kind == NodeTileKind.locked;
    final progress = v.progress;
    final levelled = found && v.nodeLevel > 1;

    // what it holds: a dungeon entrance holds its dungeon. Otherwise one
    // shows once this node's bar has unlocked it, as on the node's own
    // screen. Locked, none
    final finds = v.rates.isEmpty
        ? [(entity: v.entity, known: found)]
        : [
            for (final r in v.rates)
              (entity: r.entity, known: !locked && r.known),
          ];

    final name = Text(
      v.definition.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: locked
          ? c
                .pixel(17, height: 1, color: c.textFaint)
                .copyWith(shadows: const [])
          : c.pixel(17, height: 1),
    );

    final metaStyle = HearthText.rowMeta.copyWith(
      fontSize: 12,
      height: 1.2,
      fontWeight: FontWeight.w600,
      color: c.textMuted,
    );
    final Widget foot = locked
        ? Row(
            children: [
              Icon(
                Icons.lock_outline,
                key: const ValueKey('node-lock'),
                size: 12,
                color: c.lockedText,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  v.awaitsOtherNodes
                      ? 'Explore every node'
                      : 'Exploration ${v.unlockLevel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: metaStyle.copyWith(
                    fontWeight: FontWeight.w700,
                    color: c.lockedText,
                  ),
                ),
              ),
            ],
          )
        : found && progress != null
        ? Row(
            key: const ValueKey('node-progress'),
            children: [
              Expanded(
                child: LeafBar(
                  filled:
                      (progress.clamp(0.0, 1.0) *
                              NodeService.explorationsToFill(v.node))
                          .round(),
                  total: NodeService.explorationsToFill(v.node),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${(progress.clamp(0.0, 1.0) * 100).round()}%',
                key: const ValueKey('node-progress-label'),
                style: c
                    .pixel(13, height: 1.2, color: c.textMuted)
                    .copyWith(shadows: const []),
              ),
            ],
          )
        : Text(
            found
                ? 'Explored'
                : finds.any((f) => f.known)
                ? 'Undiscovered'
                : 'Contents unknown',
            key: const ValueKey('node-tile-meta'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: metaStyle,
          );

    final scene = SizedBox(
      height: sceneHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: _Scene(
              locked: locked,
              finds: [
                for (final f in finds)
                  f.known
                      ? _FindSprite(
                          key: ValueKey('node-find-${f.entity.name}'),
                          entity: f.entity,
                        )
                      : const UnknownFind(),
              ],
            ),
          ),
          if (!locked)
            Positioned(
              left: 6,
              top: 6,
              child: Row(
                spacing: 4,
                children: [
                  SceneChip(label: 'Lv ${v.unlockLevel}'),
                  if (levelled)
                    SceneChip(
                      key: const ValueKey('node-level'),
                      label: '★${v.nodeLevel}',
                      highlight: true,
                    ),
                ],
              ),
            ),
          if (active)
            const Positioned(right: 6, top: 6, child: _ExploringBadge()),
        ],
      ),
    );

    final tile = ExplorationTile(
      locked: locked,
      borderColor: active
          ? c.active
          : current
          ? c.active.withValues(alpha: 0.5)
          : null,
      padding: const EdgeInsets.all(5),
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          scene,
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 5,
              children: [name, foot],
            ),
          ),
        ],
      ),
    );

    final rates = [
      for (final r in v.rates)
        if (found) '${r.entity.definition.name} ${rate(r.perMinute)} a minute',
    ];
    final unknown = finds.where((f) => !f.known).length;
    final spoken = switch (v.kind) {
      NodeTileKind.found => [
        v.definition.name,
        '${v.stock} of ${v.cap}',
        if (levelled) 'node level ${v.nodeLevel}',
        if (progress != null) NodeProgressBar.spoken(progress),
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
        v.awaitsOtherNodes
            ? 'locked, needs every other node here fully explored'
            : 'locked, needs Exploration ${v.unlockLevel}',
      ],
    };
    return Semantics(
      button: onTap != null,
      label: [
        ...spoken.where((s) => s.isNotEmpty),
        if (!locked) 'Exploration ${v.unlockLevel}',
        ...rates,
        if (unknown > 0)
          unknown == 1 ? '1 find to discover' : '$unknown finds to discover',
        if (active) 'active',
      ].join(', '),
      excludeSemantics: true,
      child: KeyedSubtree(
        key: ValueKey(
          locked ? 'node-locked-${v.node.name}' : 'node-${v.node.name}',
        ),
        child: tile,
      ),
    );
  }
}

/// [NodeTile]s two to a row, each row as tall as its tallest tile, a
/// short last row left-aligned.
class NodeTileGrid extends StatelessWidget {
  const NodeTileGrid({super.key, required this.tiles});

  final List<Widget> tiles;

  static const int columns = 2;
  static const double gap = 8;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        for (var i = 0; i < tiles.length; i += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                for (var j = i; j < i + columns; j++)
                  Expanded(
                    child: j < tiles.length
                        ? tiles[j]
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A node's patch of ground: lit from below, its finds standing on a soft
/// shadow. Up to three stand in one row; more stand in two, the back row
/// smaller and a shade darker. Locked, it is a dark well of "?"s.
class _Scene extends StatelessWidget {
  const _Scene({required this.locked, required this.finds});

  final bool locked;
  final List<Widget> finds;

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    const r = BorderRadius.all(Radius.circular(ExplorationStyle.radius - 5));
    if (locked) {
      return Container(
        decoration: BoxDecoration(color: c.lockedScene, borderRadius: r),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: finds.take(4).map((_) => const UnknownFind()).toList(),
        ),
      );
    }
    final twoRows = finds.length > 3;
    final size = switch (finds.length) {
      1 || 2 => 46.0,
      3 => 38.0,
      _ => 32.0,
    };
    Widget row(Iterable<Widget> items, double size, {bool back = false}) {
      final r = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 6,
        children: [
          for (final f in items) SizedBox.square(dimension: size, child: f),
        ],
      );
      if (!back) return r;
      // the back row: a shade darker, so the front row reads in front
      return ColorFiltered(
        colorFilter: const ColorFilter.mode(
          Color(0xFFD1D1D1),
          BlendMode.modulate,
        ),
        child: r,
      );
    }

    final back = twoRows
        ? finds.take((finds.length + 1) ~/ 2)
        : const <Widget>[];
    final front = twoRows ? finds.skip(back.length) : finds;
    return ClipRRect(
      borderRadius: r,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.4),
            radius: 0.9,
            colors: [c.sceneLight, c.sceneDark],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, 0.85),
              radius: 0.7,
              colors: [
                c.progress.withValues(alpha: 0.28),
                c.progress.withValues(alpha: 0),
              ],
            ),
            border: const Border(
              top: BorderSide(color: Color(0x8C000000), width: 2),
            ),
          ),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // the shadow the finds stand on
              Positioned(
                left: 0,
                right: 0,
                bottom: 5,
                child: FractionallySizedBox(
                  widthFactor: twoRows ? 0.8 : 0.64,
                  child: Container(
                    height: 11,
                    decoration: const BoxDecoration(
                      color: Color(0x73000000),
                      borderRadius: BorderRadius.all(Radius.elliptical(80, 6)),
                    ),
                  ),
                ),
              ),
              if (twoRows)
                Positioned(bottom: 34, child: row(back, size, back: true)),
              Positioned(
                bottom: twoRows ? 8 : 12,
                child: row(front, twoRows ? size + 2 : size),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A find the player has seen, standing in a [NodeTile]'s scene: its
/// sprite over a hard drop shadow.
class _FindSprite extends StatelessWidget {
  const _FindSprite({super.key, required this.entity});

  final EntityId entity;

  @override
  Widget build(BuildContext context) {
    final image = EnumImageProviderLookup.resolveDynamic(entity);
    return LayoutBuilder(
      builder: (context, c) {
        final fallback = Center(
          child: IconRenderer(id: entity, size: c.maxHeight * 0.8),
        );
        if (image == null) return fallback;
        Widget sprite({Color? tint}) => Image(
          image: image,
          fit: BoxFit.contain,
          alignment: Alignment.bottomCenter,
          color: tint,
          colorBlendMode: tint == null ? null : BlendMode.srcIn,
          // pixel art: smoothing would blur it
          filterQuality: FilterQuality.none,
          errorBuilder: (_, _, _) => tint == null ? fallback : const SizedBox(),
        );
        return Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            Transform.translate(
              offset: const Offset(0, 3),
              child: sprite(tint: const Color(0x8C000000)),
            ),
            sprite(),
          ],
        );
      },
    );
  }
}

/// A find still to find: a big pixel "?". The node screen's stage uses it
/// too, at a sprite's size.
class UnknownFind extends StatelessWidget {
  const UnknownFind({super.key, this.size = 34});

  /// The glyph's font size.
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    return Center(
      key: const ValueKey('node-find-unknown'),
      child: Text(
        '?',
        style: c
            .pixel(size, height: 1, color: c.unknown)
            .copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// The compass badge on the place being explored.
class _ExploringBadge extends StatelessWidget {
  const _ExploringBadge();

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    return Container(
      key: const ValueKey('node-exploring-badge'),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        // lit along its top edge
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.09, 0.09, 1],
          colors: [c.activeHighlight, c.activeHighlight, c.active, c.active],
        ),
        boxShadow: [BoxShadow(color: c.drop, offset: const Offset(0, 2))],
      ),
      child: Icon(Icons.explore_outlined, size: 15, color: c.activeInk),
    );
  }
}

/// A found node's progress bar toward its next level: each exploration fills
/// a step, and a full bar levels the node up and starts over. The
/// percentage sits beside it.
class NodeProgressBar extends StatelessWidget {
  const NodeProgressBar({super.key, required this.progress});

  /// 0..1.
  final double progress;

  bool get full => progress >= 1;

  static String label(double progress) => '${(progress * 100).round()}%';

  static String spoken(double progress) =>
      'progress ${(progress * 100).round()} percent';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final gold = context.gameColors.exploration;
    return Row(
      key: const ValueKey('node-progress'),
      children: [
        Expanded(
          child: FillBar(
            value: progress.clamp(0.0, 1.0),
            height: 6,
            backgroundColor: palette.track,
            foregroundColor: gold,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label(progress),
          key: const ValueKey('node-progress-label'),
          style: HearthText.rowMeta.copyWith(
            fontSize: 12,
            height: 1.15,
            fontWeight: FontWeight.w800,
            color: full ? gold : palette.textMuted,
          ),
        ),
      ],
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
