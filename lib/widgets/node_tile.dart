import 'dart:math';

import 'package:flutter/material.dart';

import '../catalogs/entities/entities.dart';
import '../catalogs/zones/nodes/node_definition.dart';
import '../data/node_view.dart';
import '../theme/hearth_text.dart';
import '../utilities/image_resolver.dart';
import 'exploration_style.dart';
import 'fill_bar.dart';
import 'icon_renderer.dart';

/// One of a zone's nodes on the exploration screen's grid
/// (design/EXPLORATION_NODES.md): its name, a grid of the entities on its
/// table, and a thin bar for the explore action running on it.
///
/// - Each discovered entity shows its art and the rate the node adds of it
///   a minute. An undiscovered one is a "???" with no label.
/// - The selected node — what the action button explores — wears the
///   zone's active border.
/// - When an action discovers entities here, each one's cell flashes once
///   ([flashSequence] moves on, [flashEntries] names them).
/// - Locked: fainter, every entity a "???", a lock and the Exploration
///   level it wants. It can't be tapped.
///
/// The first tap selects a node; tapping the selected one opens its
/// details. The screen decides which through [onTap].
class ExploreNodeTile extends StatelessWidget {
  const ExploreNodeTile({
    super.key,
    required this.view,
    this.active = false,
    this.progress,
    this.ticker,
    this.flashSequence = 0,
    this.flashEntries = const {},
    this.onTap,
  });

  final NodeView view;

  /// Exploring this node is the action running.
  final bool active;

  /// How far the running action is, 0..1, sampled per frame; drawn only
  /// while [active].
  final double Function()? progress;

  /// What ticks while the action runs, so [progress] is re-sampled each
  /// frame: the action timing loop on the screen.
  final Listenable? ticker;

  /// Bumped for each live action; with [flashEntries], what flashes.
  final int flashSequence;

  /// The entities the latest action discovered here.
  final Set<NodeEntry> flashEntries;
  final VoidCallback? onTap;

  /// A rate a minute, to a tenth below 10.
  /// [perMinute] to two significant figures (a whole number from 10 up),
  /// trailing zeros dropped: 34, 2.8, 0.28, 0.028. A discovery adds only a
  /// small share of a node's full rate, so early rates sit well under one.
  static String rate(double perMinute) {
    if (perMinute <= 0) return '0';
    if (perMinute >= 10) return perMinute.round().toString();
    final digits = (1 - (log(perMinute) / ln10).floor()).clamp(1, 6);
    final s = perMinute.toStringAsFixed(digits);
    return s.contains('.') ? s.replaceAll(RegExp(r'\.?0+$'), '') : s;
  }

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    final v = view;
    final locked = v.locked;

    final name = Text(
      v.definition.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: locked
          ? c
                .pixel(16, height: 1, color: c.textFaint)
                .copyWith(shadows: const [])
          : c.pixel(16, height: 1),
    );
    final metaStyle = HearthText.rowMeta.copyWith(
      fontSize: 11,
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: locked ? c.lockedText : c.textMuted,
    );
    final header = Row(
      children: [
        Expanded(child: name),
        if (locked) ...[
          Icon(
            Icons.lock_outline,
            key: const ValueKey('node-lock'),
            size: 12,
            color: c.lockedText,
          ),
          const SizedBox(width: 3),
        ],
        Text('Lv ${v.unlockLevel}', style: metaStyle),
      ],
    );

    final cells = Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final e in v.entities)
          _EntityCell(
            key: ValueKey('node-cell-${v.node.name}-${e.entry.key}'),
            cell: e,
            locked: locked,
            flashSequence: flashEntries.contains(e.entry)
                ? flashSequence
                : null,
          ),
      ],
    );

    final bar = SizedBox(
      height: 4,
      child: active && progress != null && ticker != null
          ? AnimatedBuilder(
              animation: ticker!,
              builder: (context, _) => FillBar(
                key: const ValueKey('node-action-progress'),
                value: progress!().clamp(0.0, 1.0),
                height: 4,
                borderRadius: 2,
                backgroundColor: c.track,
                foregroundColor: c.progress,
              ),
            )
          : FillBar(
              value: 0,
              height: 4,
              borderRadius: 2,
              backgroundColor: c.track,
              foregroundColor: c.progress,
            ),
    );

    final tile = ExplorationTile(
      locked: locked,
      borderColor: v.selected && !locked ? c.active : null,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      onTap: locked ? null : onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [header, cells, bar],
      ),
    );

    final unknown = v.entities.where((e) => !e.discovered).length;
    return Semantics(
      button: !locked && onTap != null,
      selected: v.selected,
      label: [
        v.definition.name,
        if (locked) 'locked, needs Exploration ${v.unlockLevel}',
        if (v.fullyExplored) 'fully explored',
        for (final e in v.entities)
          if (e.discovered && !locked)
            '${e.entity.definition.name} spawns ${rate(e.perMinute)} a minute more',
        if (unknown > 0)
          unknown == 1 ? '1 undiscovered' : '$unknown undiscovered',
        if (active) 'exploring',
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

/// One entity on a node tile: its art and rate, or a "???" while
/// undiscovered. Flashes once each time [flashSequence] moves on.
class _EntityCell extends StatefulWidget {
  const _EntityCell({
    super.key,
    required this.cell,
    required this.locked,
    this.flashSequence,
  });

  final NodeEntityCell cell;
  final bool locked;

  /// The sequence of the latest action that discovered this entity; null
  /// when the latest action didn't.
  final int? flashSequence;

  static const double width = 48;
  static const double art = 30;
  static const Duration flash = Duration(milliseconds: 700);

  @override
  State<_EntityCell> createState() => _EntityCellState();
}

class _EntityCellState extends State<_EntityCell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: _EntityCell.flash,
  );

  @override
  void didUpdateWidget(_EntityCell old) {
    super.didUpdateWidget(old);
    final seq = widget.flashSequence;
    if (seq != null && seq != old.flashSequence) _flash.forward(from: 0);
  }

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    final cell = widget.cell;
    final known = cell.discovered && !widget.locked;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: _EntityCell.art,
          child: known
              ? FindSprite(
                  key: ValueKey('node-find-${cell.entry.key}'),
                  entity: cell.entity,
                  size: _EntityCell.art,
                )
              : const UnknownFind(size: 15, label: '???'),
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 13,
          child: known
              ? Text(
                  '+${ExploreNodeTile.rate(cell.perMinute)}/m',
                  key: ValueKey('node-rate-${cell.entry.key}'),
                  maxLines: 1,
                  style: c
                      .pixel(12, height: 1.1, color: c.textMuted)
                      .copyWith(shadows: const []),
                )
              : null,
        ),
      ],
    );
    return SizedBox(
      width: _EntityCell.width,
      child: AnimatedBuilder(
        animation: _flash,
        builder: (context, child) => Stack(
          children: [
            child!,
            if (_flash.isAnimating)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    key: ValueKey('discovery-flash-${cell.entry.key}'),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: c.progress.withValues(
                        alpha: 0.45 * (1 - _flash.value),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        child: body,
      ),
    );
  }
}

/// [ExploreNodeTile]s two to a row, each row as tall as its tallest tile, a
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

/// A find the player has seen, on an [ExploreNodeTile]: its
/// sprite over a hard drop shadow, [size] square. The size is fixed rather
/// than read off the layout, so the tile grid can size its rows to their
/// tallest tile.
class FindSprite extends StatelessWidget {
  const FindSprite({super.key, required this.entity, required this.size});

  final EntityId entity;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = EnumImageProviderLookup.resolveDynamic(entity);
    final fallback = Center(
      child: IconRenderer(id: entity, size: size * 0.8),
    );
    if (image == null) return SizedBox.square(dimension: size, child: fallback);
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
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          Transform.translate(
            offset: const Offset(0, 3),
            child: sprite(tint: const Color(0x8C000000)),
          ),
          sprite(),
        ],
      ),
    );
  }
}

/// An entity still undiscovered: a big pixel "?".
class UnknownFind extends StatelessWidget {
  const UnknownFind({super.key, this.size = 34, this.label = '?'});

  /// The glyph's font size.
  final double size;

  /// What it reads: "?", or "???" on a node tile's entity cell.
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    return Center(
      key: const ValueKey('node-find-unknown'),
      child: Text(
        label,
        style: c
            .pixel(size, height: 1, color: c.unknown)
            .copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
