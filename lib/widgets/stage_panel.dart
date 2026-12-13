import 'dart:async';

import 'package:flutter/material.dart';

import '../data/regen_details.dart';
import '../theme/game_colors.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../theme/zone_palette.dart';
import '../utilities/util.dart';
import 'countdown_timer.dart';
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
  /// level. The sprite stays centred, as on every stage, so the heading is
  /// held to the room left of it and wraps rather than run under it.
  final Widget? heading;

  /// Half the widest sprite a stage draws (a boss's, 96) and a gap: what
  /// a [heading] keeps clear of the centre.
  static const double _headingClearance = 56;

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
        child: LayoutBuilder(
          builder: (context, constraints) => _stack(constraints.maxWidth),
        ),
      ),
    );
  }

  Widget _stack(double width) {
    return Stack(
      children: [
        // the sprite is centred, as on every stage; with a banner it is
        // centred in the room left under it
        Positioned.fill(
          top: banner == null ? 0 : 10 + bannerHeight,
          bottom: footer == null || footerHeight <= 0 ? 0 : 10 + footerHeight,
          child: Align(child: sprite),
        ),
        if (banner != null)
          Positioned(left: 12, right: 12, top: 10, child: banner!),
        if (heading != null)
          Positioned(
            left: 14,
            top: 12,
            width: (width / 2 - 14 - _headingClearance).clamp(
              0.0,
              double.infinity,
            ),
            child: heading!,
          ),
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
        if (corner != null) Positioned(right: 12, bottom: 12, child: corner!),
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
            alignment: Alignment(0.55, buffs == null ? -0.35 : 0.05),
            child: IgnorePointer(child: hit!),
          ),
      ],
    );
  }
}

/// How many are left, in the corner of a stage panel: the number only,
/// unless a [label] says it in words ("3 of 10 left", "Boss").
///
/// With [regen], a zone's farm pool whose nodes regrow, it is a strip for a
/// stage's footer, [regenHeight] tall and as wide as it is given: "12/20
/// left" at one end and "+1 in 00:14" (or "Full") at the other, over a bar
/// along its bottom edge filling as the next one grows back. It samples
/// [regen] a few times a second, so the clock ticks and the count goes up
/// without the screen rebuilding.
class StageCountPill extends StatelessWidget {
  const StageCountPill({
    super.key,
    required this.count,
    required this.borderColor,
    this.label,
    this.color,
    this.regen,
    this.onTap,
  });

  /// The strip's height with [regen], for the stage's footerHeight.
  static const double regenHeight = _RegenPill.height;

  /// Tapping the count, e.g. to open the regen details popup. With one the
  /// pill wears an info mark, so the tap can be found.
  final VoidCallback? onTap;

  /// The pool's count, cap and regrowth, read fresh on every tick.
  final RegenDetails? Function()? regen;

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
        _RegenPill(
          regen: regen!,
          fallbackCount: count,
          borderColor: borderColor,
          color: color,
          showInfo: onTap != null,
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

/// [StageCountPill] for a farm pool: the count of its cap, when the next
/// one is due, and a bar of how far it has grown, across a stage's foot.
class _RegenPill extends StatefulWidget {
  const _RegenPill({
    required this.regen,
    required this.fallbackCount,
    required this.borderColor,
    required this.showInfo,
    this.color,
  });

  final RegenDetails? Function() regen;
  final int fallbackCount;
  final Color borderColor;
  final bool showInfo;
  final Color? color;

  static const double height = 26;

  /// The regrowth bar along the pill's bottom edge.
  static const double barHeight = 3;

  /// How often the pill samples the regrowth: smooth enough for the bar to
  /// read as moving, rare enough to cost nothing (and to let tests settle).
  static const Duration tick = Duration(milliseconds: 250);

  /// What the pill says after the count: when the next one is due, or that
  /// the pool is full. Null when nothing feeds the pool.
  static String? status(RegenDetails d) {
    if (d.count >= d.cap) return 'Full';
    final period = d.period;
    final progress = d.progress;
    if (period == null || progress == null) return null;
    return '+1 in ${CountdownTimer.formatClock(period * (1 - progress))}';
  }

  @override
  State<_RegenPill> createState() => _RegenPillState();
}

class _RegenPillState extends State<_RegenPill> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_RegenPill.tick, (_) {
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
    final d = widget.regen();
    final count = d?.count ?? widget.fallbackCount;
    final status = d == null ? null : _RegenPill.status(d);
    final full = d != null && count >= d.cap;
    // full, the bar stands filled and dimmed: nothing is growing
    final fill = full ? 1.0 : (d?.progress ?? 0);
    final barColor = context.gameColors.exploration;
    final countText = d == null
        ? Util.formatShortCount(count)
        : '${Util.formatShortCount(count)}/${Util.formatShortCount(d.cap)}';
    final semantics = [
      d == null ? '$count left' : '$count of ${d.cap} left',
      if (full) 'full' else if (status != null) 'next one $status',
    ].join(', ');

    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: Container(
        key: const ValueKey('stage-count-regen'),
        height: _RegenPill.height,
        decoration: BoxDecoration(
          color: palette.bg.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(_RegenPill.height / 2),
          border: Border.all(color: widget.borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.only(
                left: 10,
                right: widget.showInfo ? 6 : 10,
                bottom: _RegenPill.barHeight - 1,
              ),
              child: Row(
                children: [
                  Text(
                    '$countText left',
                    key: const ValueKey('stage-count-regen-count'),
                    style: HearthText.timer.copyWith(
                      fontSize: 13,
                      // none standing: the count turns to the warning colour,
                      // so an empty pool reads as spent, not as a number
                      color: count <= 0
                          ? context.gameColors.levelHard
                          : widget.color ?? palette.text,
                    ),
                  ),
                  const Spacer(),
                  if (status != null)
                    Text(
                      status,
                      key: const ValueKey('stage-count-regen-status'),
                      style: HearthText.timer.copyWith(
                        fontSize: 12,
                        // none standing: the wait is what the screen is
                        // doing, so it reads in the bar's colour
                        color: count <= 0 ? barColor : palette.textMuted,
                      ),
                    ),
                  if (widget.showInfo) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.info_outline_rounded,
                      size: 13,
                      color: palette.textMuted,
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _RegenPill.barHeight,
              child: FractionallySizedBox(
                key: const ValueKey('stage-count-regen-bar'),
                alignment: Alignment.centerLeft,
                widthFactor: fill.clamp(0.0, 1.0),
                child: ColoredBox(
                  color: full ? barColor.withValues(alpha: 0.4) : barColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
