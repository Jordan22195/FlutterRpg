import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/game_colors.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../theme/zone_palette.dart';
import '../utilities/util.dart';
import 'stage_buff_icons.dart';

/// The big tinted panel the subject of a combat or crafting screen stands
/// in: the same tints as the sprite frames, at radius 20, with the sprite
/// centred.
class StagePanel extends StatelessWidget {
  const StagePanel({
    super.key,
    required this.tint,
    required this.sprite,
    this.height = 164,
    this.corner,
    this.leading,
    this.onTap,
    this.outline,
    this.heading,
    this.isBoss = false,
    this.hit,
    this.footer,
    this.footerRightInset = 0,
    this.footerHeight = 0,
    this.banner,
    this.bannerHeight = 0,
    this.side,
    this.spotlight,
    this.buffs,
  });

  /// Pinned to the top-right corner, e.g. the player's [StageBuffIcons].
  /// It shares the corner with [side], so a stage takes one or the other.
  /// With one, [hit] floats a little lower so the two don't meet. Leave it
  /// null while nothing would draw there, so [hit] keeps its place.
  final Widget? buffs;

  /// Lights the subject in a pool of this colour on a clear panel, in place
  /// of the tinted fill — for a stage standing
  /// over the zone's art, where a solid box would hide the place.
  final Color? spotlight;

  /// Pinned down the right edge from the top, between any [banner] and a
  /// [footer] with a [footerHeight], e.g. a fire's burn levels.
  final Widget? side;

  /// Pinned across the top edge, e.g. a row of chips over the subject.
  /// The sprite and [leading] stand below its [bannerHeight].
  final Widget? banner;
  final double bannerHeight;

  /// Pinned along the bottom edge from the left, e.g. a fire's fuel gauge.
  /// [footerRightInset] keeps it clear of [corner]. A [footerHeight] keeps
  /// the sprite and [leading] above it; without one it floats over them.
  final Widget? footer;
  final double footerRightInset;
  final double footerHeight;

  /// The last hit on the subject, floated up beside the sprite — clear of
  /// every bar, where the eye already is.
  final Widget? hit;

  final SpriteTint tint;

  /// Drawn 2px in place of the tint's border — the subject's rarity, as its
  /// tile on the zone and its frame in a queue are outlined. Null keeps the
  /// tint's own 1px border.
  final Color? outline;
  final Widget sprite;
  final double height;

  /// Pinned to the bottom-right corner, e.g. a [StageCountPill].
  final Widget? corner;

  /// Pinned down the left edge, e.g. a dungeon's queue.
  final Widget? leading;

  /// Pinned to the top-left corner, e.g. a dungeon member's name and
  /// level. With one, the sprite stands a little right of centre so the
  /// two don't meet.
  final Widget? heading;

  /// A dungeon boss: the panel wears the boss's gold frame — 2px of
  /// [GameColors.bossFrame] with a 2px dark line inside it — over any
  /// [outline].
  final bool isBoss;
  final VoidCallback? onTap;

  static const double _bossBorder = 2;

  Color get _lit => Color.lerp(spotlight, Colors.white, 0.3)!;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          // under a spotlight the panel is a darkened glass pane over the
          // zone art, so its edge reads as a deliberate frame
          color: spotlight == null
              ? tint.fill
              : Colors.black.withValues(alpha: 0.32),
          // the pool is lifted toward white, so it reads as light even over
          // a backdrop of the same colour
          gradient: spotlight == null
              ? null
              : RadialGradient(
                  center: const Alignment(0, 0.1),
                  radius: 0.75,
                  colors: [
                    _lit.withValues(alpha: 0.45),
                    _lit.withValues(alpha: 0.14),
                    _lit.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.55, 1],
                ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isBoss
                ? GameColors.bossFrame
                : outline ??
                      (spotlight == null
                          ? tint.border
                          : _lit.withValues(alpha: 0.35)),
            width: isBoss || outline != null ? _bossBorder : 1,
          ),
        ),
        foregroundDecoration: isBoss
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(20 - _bossBorder),
                border: Border.all(
                  color: context.palette.bossFrameInner,
                  width: _bossBorder,
                ),
              )
            : null,
        child: Stack(
          children: [
            // with a banner the sprite is centred in the room left under it
            Positioned.fill(
              top: banner == null ? 0 : 10 + bannerHeight,
              bottom: footer == null || footerHeight <= 0
                  ? 0
                  : 10 + footerHeight,
              child: Align(
                alignment: heading == null
                    ? Alignment.center
                    : const Alignment(0.3, 0.4),
                child: sprite,
              ),
            ),
            if (banner != null)
              Positioned(left: 12, right: 12, top: 10, child: banner!),
            if (heading != null) Positioned(left: 14, top: 12, child: heading!),
            if (leading != null)
              Positioned(
                left: 10,
                top: banner == null ? 10 : 16 + bannerHeight,
                bottom: footer == null || footerHeight <= 0
                    ? 10
                    : 16 + footerHeight,
                child: leading!,
              ),
            if (footer != null)
              Positioned(
                left: 10,
                right: 12 + footerRightInset,
                bottom: 10,
                child: footer!,
              ),
            if (side != null)
              Positioned(
                right: 12,
                top: 10,
                bottom: footer == null || footerHeight <= 0
                    ? 10
                    : 16 + footerHeight,
                child: side!,
              ),
            if (corner != null)
              Positioned(right: 12, bottom: 12, child: corner!),
            if (buffs != null)
              Positioned(
                right: StageBuffIcons.insetRight,
                top: StageBuffIcons.insetTop,
                child: buffs!,
              ),
            if (hit != null)
              Align(
                // up and to the right of the sprite, wherever it stands
                // and dropped below the buff icons when they're up
                alignment: heading == null
                    ? Alignment(0.55, buffs == null ? -0.35 : 0.05)
                    : Alignment(0.85, buffs == null ? -0.3 : 0.15),
                child: IgnorePointer(child: hit!),
              ),
          ],
        ),
      ),
    );
  }
}

/// How many are left, in the corner of a stage panel: the number only,
/// unless a [label] says it in words ("3 of 10 left", "Boss").
///
/// With [regen], the count sits in a circle instead, ringed by how far the
/// next one is through growing back — a zone's farm pool, whose nodes
/// regrow. The ring samples [regen] a few times a second, count included,
/// so it moves and the number ticks up without the screen rebuilding.
class StageCountPill extends StatelessWidget {
  const StageCountPill({
    super.key,
    required this.count,
    required this.borderColor,
    this.label,
    this.color,
    this.regen,
    this.ringColor,
    this.onTap,
  });

  /// Tapping the count, e.g. to open the regen details popup.
  final VoidCallback? onTap;

  /// The regrowth arc's colour; the exploration gold by default.
  final Color? ringColor;

  /// The count and the next one's regrowth, 0..1 (null while full), read
  /// fresh on every tick.
  final ({int count, double? progress})? Function()? regen;

  final int count;
  final Color borderColor;

  /// Shown in place of the bare count.
  final String? label;

  /// The text colour; the palette's text by default.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (regen != null && label == null) {
      return _tappable(
        _RegenCountRing(
          regen: regen!,
          fallbackCount: count,
          borderColor: borderColor,
          color: color,
          ringColor: ringColor,
        ),
      );
    }
    return _tappable(_pill(palette));
  }

  Widget _tappable(Widget child) => onTap == null
      ? child
      : GestureDetector(
          key: const ValueKey('stage-count-tap'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: child,
        );

  Widget _pill(ZonePalette palette) {
    return Semantics(
      label: label ?? '$count left',
      excludeSemantics: true,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: palette.bg.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        alignment: Alignment.center,
        child: Text(
          label ?? Util.formatShortCount(count),
          style: HearthText.timer.copyWith(
            fontSize: label == null ? 14 : 13,
            color: color ?? palette.text,
          ),
        ),
      ),
    );
  }
}

/// [StageCountPill]'s count in a circle, ringed by its regrowth.
class _RegenCountRing extends StatefulWidget {
  const _RegenCountRing({
    required this.regen,
    required this.fallbackCount,
    required this.borderColor,
    this.color,
    this.ringColor,
  });

  final ({int count, double? progress})? Function() regen;
  final int fallbackCount;
  final Color borderColor;
  final Color? color;
  final Color? ringColor;

  /// The circle's size: room for a three-digit count inside the ring.
  static const double size = 38;

  /// How often the ring samples the regrowth: smooth enough to read as
  /// moving, rare enough to cost nothing (and to let tests settle).
  static const Duration tick = Duration(milliseconds: 250);

  @override
  State<_RegenCountRing> createState() => _RegenCountRingState();
}

class _RegenCountRingState extends State<_RegenCountRing> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_RegenCountRing.tick, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final status = widget.regen();
    final count = status?.count ?? widget.fallbackCount;
    final progress = status?.progress;
    return Semantics(
      label: progress == null
          ? '$count left'
          : '$count left, next one ${(progress * 100).round()} percent grown',
      excludeSemantics: true,
      child: SizedBox(
        key: const ValueKey('stage-count-regen'),
        width: _RegenCountRing.size,
        height: _RegenCountRing.size,
        child: CustomPaint(
          painter: _RegenRingPainter(
            progress: progress,
            track: widget.borderColor,
            fill: widget.ringColor ?? context.gameColors.exploration,
            background: palette.bg.withValues(alpha: 0.8),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  Util.formatShortCount(count),
                  style: HearthText.timer.copyWith(
                    fontSize: 14,
                    color: widget.color ?? palette.text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A filled disc, its track ring, and the arc of [progress] over the track
/// from twelve o'clock, clockwise. No arc while [progress] is null.
class _RegenRingPainter extends CustomPainter {
  _RegenRingPainter({
    required this.progress,
    required this.track,
    required this.fill,
    required this.background,
  });

  final double? progress;
  final Color track;
  final Color fill;
  final Color background;

  static const double _stroke = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - _stroke / 2;
    canvas.drawCircle(center, radius, Paint()..color = background);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke,
    );
    final p = progress;
    if (p == null || p <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * p,
      false,
      Paint()
        ..color = fill
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RegenRingPainter old) =>
      old.progress != progress ||
      old.track != track ||
      old.fill != fill ||
      old.background != background;
}
