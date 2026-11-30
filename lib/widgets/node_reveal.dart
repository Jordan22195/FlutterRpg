import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/node_reveal.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import 'sprite_frame.dart';

/// Plays a [NodeReveal] (design/NODE_REVEAL.md, option A2): owns the one
/// clock the herd on the stage and the tally under it both read, and fires
/// the haptics as the beats land. The explore loop is never touched; the
/// reveal only draws over it.
class NodeRevealPlayer {
  NodeRevealPlayer({required TickerProvider vsync})
    : controller = AnimationController(vsync: vsync) {
    controller.addListener(_haptics);
  }

  final AnimationController controller;

  NodeReveal? _reveal;
  NodeRevealTimeline? _timeline;
  int _fired = -1;

  NodeReveal? get reveal => _reveal;
  NodeRevealTimeline? get timeline => _timeline;

  /// Whether the herd still holds the stage: from the blow until the rays
  /// have faded. The tally stays after, for the rest of the visit.
  bool get playing => _reveal != null && controller.isAnimating;

  /// Milliseconds since the blow.
  double get ms => controller.value * (_timeline?.total ?? 0);

  /// Starts [reveal] from its blow. [still] (reduced motion) jumps to the
  /// end: the found stage and the full tally, with nothing moving.
  void play(NodeReveal reveal, {bool still = false}) {
    _reveal = reveal;
    final timeline = _timeline = NodeRevealTimeline(reveal);
    controller.duration = timeline.duration;
    _fired = -1;
    if (still) {
      _fired = reveal.count;
      controller.value = 1;
      return;
    }
    HapticFeedback.heavyImpact();
    controller.forward(from: 0);
  }

  /// A light tick for each pop, and the heavy one for the last.
  void _haptics() {
    final timeline = _timeline;
    final reveal = _reveal;
    if (timeline == null || reveal == null) return;
    final now = ms;
    while (_fired + 1 < reveal.count && now >= timeline.popAt(_fired + 1)) {
      _fired++;
      if (_fired == reveal.count - 1) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
  }

  void dispose() => controller.dispose();

  /// How far the stage is jolted at [ms]: the blow's flash, then a small
  /// kick for each pop and a big one for the last.
  Offset shakeAt(double ms) {
    final timeline = _timeline;
    final reveal = _reveal;
    if (timeline == null || reveal == null) return Offset.zero;
    var amount = 0.0;
    final sinceFlash = ms - NodeRevealTimeline.hold;
    if (sinceFlash >= 0 && sinceFlash < NodeRevealTimeline.flash) {
      amount = 9 * (1 - sinceFlash / NodeRevealTimeline.flash);
    }
    for (var i = 0; i < reveal.count; i++) {
      final d = ms - timeline.popAt(i);
      if (d < 0 || d >= 110) continue;
      final peak = i == reveal.count - 1 ? 10.0 : 4.0;
      amount = math.max(amount, peak * (1 - d / 110));
    }
    if (amount <= 0) return Offset.zero;
    // deterministic jitter, so a frame always draws the same
    return Offset(
      math.sin(ms * 1.7) * amount / 2,
      math.cos(ms * 2.3) * amount / 2,
    );
  }
}

/// The herd on the stage: 3–5 small silhouettes (or "?" glyphs for a
/// secret, signposts for a road) that shatter to colour one at a time, left
/// to right, the last with the big burst and the rays behind. The ribbon
/// drops in over it, and the name locks in along the foot.
class NodeRevealHerd extends StatelessWidget {
  const NodeRevealHerd({super.key, required this.player});

  final NodeRevealPlayer player;

  /// Where each slot stands, as fractions of the stage, for each herd size.
  /// The lower ones are drawn bigger and in front.
  static const Map<int, List<(double, double)>> layouts = {
    1: [(0.5, 0.46)],
    3: [(0.24, 0.56), (0.5, 0.38), (0.76, 0.56)],
    4: [(0.26, 0.36), (0.74, 0.34), (0.38, 0.66), (0.62, 0.68)],
    5: [(0.18, 0.36), (0.5, 0.3), (0.82, 0.38), (0.33, 0.66), (0.67, 0.68)],
  };

  static const double _slotSize = 40;
  static const double _soloSize = 96;

  @override
  Widget build(BuildContext context) {
    final reveal = player.reveal!;
    final timeline = player.timeline!;
    final gold = context.gameColors.exploration;
    final spark = reveal.secret || reveal.kind == NodeRevealKind.road
        ? gold
        : const Color(0xFF0B0B0B);
    final slots = layouts[reveal.count] ?? layouts[3]!;
    // pop order: left to right
    final order = List<int>.generate(slots.length, (i) => i)
      ..sort((a, b) => slots[a].$1.compareTo(slots[b].$1));
    final popIndex = {for (var k = 0; k < order.length; k++) order[k]: k};
    // drawn back to front
    final depth = List<int>.generate(slots.length, (i) => i)
      ..sort((a, b) => slots[a].$2.compareTo(slots[b].$2));
    return AnimatedBuilder(
      animation: player.controller,
      builder: (context, _) {
        final ms = player.ms;
        return LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth, h = box.maxHeight;
            final center = Offset(w / 2, h * 0.48);
            final raysIn = (ms - timeline.lastPop).clamp(0, 400) / 400;
            final raysOut =
                1 - ((ms - (timeline.total - 600)).clamp(0, 600) / 600);
            final children = <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  key: const ValueKey('node-reveal-rays'),
                  painter: _RaysPainter(
                    center: center,
                    turn: ms / 2400,
                    alpha: 0.28 * raysIn * raysOut,
                    color: gold,
                  ),
                ),
              ),
            ];
            for (final i in depth) {
              final (fx, fy) = slots[i];
              final popAt = timeline.popAt(popIndex[i]!);
              final d = ms - popAt;
              final size = reveal.count == 1
                  ? _soloSize
                  : _slotSize * (0.9 + fy * 0.35);
              final scale = d < 0
                  ? 1.0
                  : d < 160
                  ? 0.8 + 0.4 * math.sin(math.min(1, d / 120) * math.pi / 2)
                  : d < NodeRevealTimeline.popTime
                  ? 1.2 - (d - 160) / 100 * 0.2
                  : 1.0;
              final bob = math.sin(ms / 600 + i * 1.3) * 1.5;
              children.add(
                Positioned(
                  left: fx * w - size / 2,
                  top: fy * h - size / 2 + bob,
                  width: size,
                  height: size,
                  child: Transform.scale(
                    scale: scale,
                    child: _slot(
                      context,
                      reveal,
                      i,
                      popped: d >= 0,
                      size: size,
                    ),
                  ),
                ),
              );
            }
            children.add(
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const ValueKey('node-reveal-shatter'),
                    painter: _ShardsPainter(
                      ms: ms,
                      points: [
                        for (var i = 0; i < slots.length; i++)
                          (
                            Offset(slots[i].$1 * w, slots[i].$2 * h),
                            timeline.popAt(popIndex[i]!),
                            popIndex[i] == slots.length - 1,
                          ),
                      ],
                      shard: const Color(0xFF0B0B0B),
                      spark: spark,
                      gold: gold,
                    ),
                  ),
                ),
              ),
            );
            // the blow's white flash, after the hold
            final f = ms - NodeRevealTimeline.hold;
            if (f >= 0 && f < NodeRevealTimeline.flash) {
              children.add(
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: Colors.white.withValues(
                        alpha: 0.8 * (1 - f / NodeRevealTimeline.flash),
                      ),
                    ),
                  ),
                ),
              );
            }
            children.add(
              Positioned(
                left: 8,
                right: 8,
                bottom: 6,
                child: Text(
                  _scrambled(reveal, timeline, ms),
                  key: const ValueKey('node-reveal-name'),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: HearthText.timer.copyWith(
                    fontSize: 16,
                    color: context.palette.text,
                  ),
                ),
              ),
            );
            children.add(_ribbon(context, reveal, timeline, ms, gold));
            return Stack(clipBehavior: Clip.hardEdge, children: children);
          },
        );
      },
    );
  }

  Widget _slot(
    BuildContext context,
    NodeReveal reveal,
    int i, {
    required bool popped,
    required double size,
  }) {
    const black = Color(0xFF0B0B0B);
    final entity = reveal.herdAt(i);
    if (entity == null) {
      return Icon(
        Icons.signpost_outlined,
        size: size,
        color: popped ? context.gameColors.exploration : black,
      );
    }
    if (!popped && reveal.secret) {
      return FittedBox(
        child: Text(
          '?',
          style: HearthText.timer.copyWith(color: black, fontSize: 40),
        ),
      );
    }
    final art = SpriteFrame.sprite(entity, size: size);
    if (popped) return art;
    return Opacity(
      opacity: 0.8,
      child: ColorFiltered(
        colorFilter: const ColorFilter.mode(black, BlendMode.srcIn),
        child: art,
      ),
    );
  }

  /// The name as a slot machine: each letter cycles glyphs until its turn
  /// to lock, left to right. "? ? ?" before the herd is through.
  static String _scrambled(
    NodeReveal reveal,
    NodeRevealTimeline timeline,
    double ms,
  ) {
    final name = reveal.name;
    if (ms < timeline.nameStart) {
      return reveal.kind == NodeRevealKind.road ? 'A road out' : '? ? ?';
    }
    final locked = ((ms - timeline.nameStart) / NodeRevealTimeline.perLetter)
        .floor();
    if (locked >= name.length) return name;
    const glyphs = '#%&?@*\$';
    final tick = (ms / 50).floor();
    final out = StringBuffer();
    for (var i = 0; i < name.length; i++) {
      out.write(
        i < locked || name[i] == ' '
            ? name[i]
            : glyphs[(tick * 7 + i * 13) % glyphs.length],
      );
    }
    return out.toString();
  }

  Widget _ribbon(
    BuildContext context,
    NodeReveal reveal,
    NodeRevealTimeline timeline,
    double ms,
    Color gold,
  ) {
    // drops in with an overshoot once the name locks
    final p = ((ms - timeline.ribbonAt) / 350).clamp(0.0, 1.0);
    final drop = Curves.easeOutBack.transform(p);
    return Positioned(
      top: 8 - 40 * (1 - drop),
      left: 0,
      right: 0,
      child: Opacity(
        opacity: p > 0 ? 1 : 0,
        child: Center(
          child: Container(
            key: const ValueKey('node-reveal-ribbon'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(
              color: gold,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              reveal.ribbon,
              style: HearthText.rowMeta.copyWith(
                fontSize: 11,
                letterSpacing: 2,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF412402),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Under the stage once the ribbon lands: each farm the find fed, before
/// and after, then the xp it paid — popping in on their own beats. It stays
/// for the rest of the visit.
class NodeRevealTally extends StatelessWidget {
  const NodeRevealTally({super.key, required this.player});

  final NodeRevealPlayer player;

  @override
  Widget build(BuildContext context) {
    final reveal = player.reveal!;
    final timeline = player.timeline!;
    return AnimatedBuilder(
      animation: player.controller,
      builder: (context, _) {
        final ms = player.ms;
        final rows = <(String, String)>[
          for (final f in reveal.farms) (f.entity.definition.name, f.line),
          if (reveal.kind == NodeRevealKind.road) ('Road out', 'On the map'),
          if (reveal.kind == NodeRevealKind.dungeon)
            ('Dungeon', 'Entrance found'),
        ];
        final xpRow = rows.length;
        final xpP = ((ms - timeline.rowAt(xpRow)) / 600).clamp(0.0, 1.0);
        rows.add(('Exploration xp', '+${(reveal.bonusXp * xpP).round()}'));
        return Column(
          key: const ValueKey('node-reveal-tally'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++)
              _row(
                context,
                rows[i],
                ((ms - timeline.rowAt(i)) / NodeRevealTimeline.rowTime).clamp(
                  0.0,
                  1.0,
                ),
                accent: i < reveal.farms.length,
              ),
          ],
        );
      },
    );
  }

  Widget _row(
    BuildContext context,
    (String, String) row,
    double p, {
    required bool accent,
  }) {
    final scale = 0.6 + 0.4 * Curves.easeOutBack.transform(p);
    return Opacity(
      opacity: p,
      child: Transform.scale(
        scale: scale,
        child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: context.palette.bg.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.palette.divider),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  row.$1,
                  style: HearthText.rowMeta.copyWith(
                    fontSize: 14,
                    color: context.palette.text,
                  ),
                ),
              ),
              Text(
                row.$2,
                style: HearthText.rowMeta.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: accent
                      ? context.gameColors.exploration
                      : context.palette.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Slowly turning light rays behind the herd once the last image pops.
class _RaysPainter extends CustomPainter {
  _RaysPainter({
    required this.center,
    required this.turn,
    required this.alpha,
    required this.color,
  });

  final Offset center;
  final double turn;
  final double alpha;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (alpha <= 0) return;
    final paint = Paint()..color = color.withValues(alpha: alpha);
    final reach = size.longestSide;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(turn);
    for (var i = 0; i < 10; i++) {
      canvas.rotate(math.pi / 5);
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(-12, -reach)
          ..lineTo(12, -reach)
          ..close(),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RaysPainter old) =>
      old.turn != turn || old.alpha != alpha || old.color != color;
}

/// Each image's silhouette breaking off as square shards, with a ring, as
/// it pops; the last throws twice as many, with sparks.
class _ShardsPainter extends CustomPainter {
  _ShardsPainter({
    required this.ms,
    required this.points,
    required this.shard,
    required this.spark,
    required this.gold,
  });

  final double ms;

  /// Each slot's centre, when it pops, and whether it is the last.
  final List<(Offset, int, bool)> points;
  final Color shard;
  final Color spark;
  final Color gold;

  static const double _life = 650;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (at, popAt, last) in points) {
      final d = ms - popAt;
      if (d < 0 || d >= _life) continue;
      final fade = 1 - d / _life;
      final n = last ? 20 : 10;
      final frames = d / 16;
      for (var k = 0; k < n; k++) {
        final seed = popAt * 0.013 + k * 2.399;
        final angle = seed % (2 * math.pi);
        final speed = (2 + (k * 37 % 40) / 10) * (last ? 1.6 : 1);
        final x = at.dx + math.cos(angle) * speed * frames;
        final y =
            at.dy +
            (math.sin(angle) * speed - 1.5) * frames +
            0.11 * frames * frames;
        final big = k.isEven;
        canvas.drawRect(
          Rect.fromLTWH(x, y, big ? 6 : 4, big ? 6 : 4),
          Paint()..color = (big ? shard : spark).withValues(alpha: fade),
        );
      }
      if (d < 220) {
        canvas.drawCircle(
          at,
          18 + d / 3,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = gold.withValues(alpha: 1 - d / 220),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ShardsPainter old) => old.ms != ms;
}
