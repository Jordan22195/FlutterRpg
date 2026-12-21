import 'dart:math';

import 'package:flutter/material.dart';

import '../catalogs/entities/entities.dart';
import '../catalogs/zones/nodes/node_definition.dart';
import '../data/node_view.dart';
import '../theme/game_colors.dart';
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
///   an hour ([perHour]). An undiscovered one is a "???" with no label.
/// - Under each discovered entity, a thin bar of how far it is explored:
///   yellow while it fills, green once capped.
/// - The header shows the node's explored percent, or a green check once
///   every entity on it is capped.
/// - The selected node — what the action button explores — wears the
///   zone's active border.
/// - When an action discovers entities here, each one's cell flashes once
///   ([flashSequence] moves on, [flashEntries] names them). When it misses
///   ([flashMiss]), a "miss" flashes over the tile instead.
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
    this.flashMiss = false,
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

  /// The latest action here missed: a "miss" flashes at [flashSequence].
  final bool flashMiss;
  final VoidCallback? onTap;

  /// A rate of [perMinute] as a rate an hour, to two significant figures
  /// with its unit, so every label is two to four characters and "/h":
  /// 0.4/h, 4.2/h, 42/h, 420/h, 4.2k/h, 42k/h. Under a tenth an hour reads
  /// <0.1/h; nothing reads 0/h.
  static String perHour(double perMinute) {
    final h = perMinute * 60;
    if (h <= 0) return '0/h';
    if (h < 0.095) return '<0.1/h';
    final exp = (log(h) / ln10).floor();
    final step = pow(10, exp - 1).toDouble();
    final r = (h / step).round() * step;
    if (r < 10) return '${r.toStringAsFixed(1)}/h';
    if (r < 1000) return '${r.round()}/h';
    final k = r / 1000;
    return k < 10 ? '${k.toStringAsFixed(1)}k/h' : '${k.round()}k/h';
  }

  /// [progress] as a whole percent, rounded down: "42%".
  static String percent(double progress) =>
      '${(progress * 100 + 1e-9).floor().clamp(0, 100)}%';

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
        ] else if (v.fullyExplored) ...[
          const Icon(
            Icons.check_circle,
            key: ValueKey('node-complete'),
            size: 13,
            color: GameColors.exploreCapped,
          ),
          const SizedBox(width: 5),
        ] else ...[
          Text(
            percent(v.progress),
            key: const ValueKey('node-percent'),
            style: metaStyle.copyWith(color: c.text),
          ),
          const SizedBox(width: 5),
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
        if (v.fullyExplored)
          'fully explored'
        else if (!locked)
          '${percent(v.progress)} explored',
        for (final e in v.entities)
          if (e.discovered && !locked)
            '${e.entity.definition.name} spawns ${perHour(e.perMinute)} more',
        if (unknown > 0)
          unknown == 1 ? '1 undiscovered' : '$unknown undiscovered',
        if (active) 'exploring',
      ].join(', '),
      excludeSemantics: true,
      child: KeyedSubtree(
        key: ValueKey(
          locked ? 'node-locked-${v.node.name}' : 'node-${v.node.name}',
        ),
        child: _MissFlash(
          sequence: flashMiss ? flashSequence : null,
          child: tile,
        ),
      ),
    );
  }
}

/// A "miss" that rises and fades over a node tile each time [sequence]
/// moves on; nothing while it is null.
class _MissFlash extends StatefulWidget {
  const _MissFlash({required this.sequence, required this.child});

  final int? sequence;
  final Widget child;

  static const Duration duration = Duration(milliseconds: 800);

  @override
  State<_MissFlash> createState() => _MissFlashState();
}

class _MissFlashState extends State<_MissFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: _MissFlash.duration,
  );

  @override
  void didUpdateWidget(_MissFlash old) {
    super.didUpdateWidget(old);
    final seq = widget.sequence;
    if (seq != null && seq != old.sequence) _anim.forward(from: 0);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ExplorationColors.of(context);
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _anim,
              builder: (context, _) {
                if (!_anim.isAnimating) return const SizedBox.shrink();
                final t = _anim.value;
                return Align(
                  alignment: Alignment(0, 0.2 - 0.5 * t),
                  child: Opacity(
                    opacity: (1 - t).clamp(0.0, 1.0),
                    child: Text(
                      'miss',
                      key: const ValueKey('node-miss-flash'),
                      style: c.pixel(20, color: GameColors.hitMiss),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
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
                  '+${ExploreNodeTile.perHour(cell.perMinute)}',
                  key: ValueKey('node-rate-${cell.entry.key}'),
                  maxLines: 1,
                  style: c
                      .pixel(12, height: 1.1, color: c.textMuted)
                      .copyWith(shadows: const []),
                )
              : null,
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 3,
          // sized off the cell's fixed width rather than a FillBar's
          // LayoutBuilder, which the grid's IntrinsicHeight can't measure
          child: known
              ? DecoratedBox(
                  key: ValueKey('node-progress-${cell.entry.key}'),
                  decoration: BoxDecoration(
                    color: c.track,
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      key: ValueKey('node-progress-fill-${cell.entry.key}'),
                      width: _EntityCell.width * cell.progress.clamp(0.0, 1.0),
                      decoration: BoxDecoration(
                        color: cell.capped
                            ? GameColors.exploreCapped
                            : GameColors.exploreFilling,
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                  ),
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
