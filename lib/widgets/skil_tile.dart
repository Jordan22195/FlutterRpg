import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rpg/data/skill_data.dart';
import '../controllers/level_up_controller.dart';
import '../controllers/player_data_controller.dart';
import '../data/skill_category.dart';
import '../screens/skill_detail_screen.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import '../utilities/shell_page_route.dart';
import 'icon_renderer.dart';
import 'new_chip.dart';

/// A skill's level ring: a disc in the palette's surface with the skill's
/// icon in the middle and the progress to the next level drawn around it in
/// the skill's own colour, from 12 o'clock. A maxed skill closes the ring.
///
/// The level sits in a small badge straddling the bottom of the ring,
/// outlined in the skill's colour, so the icon says which skill and the
/// badge says how far along it is. Taps through to the skill.
///
/// On a level-up the ring pops: a white flash, a springy grow and a burst of
/// pixel sparks in the skill's colour. While the skill has unlocks the
/// player has not looked at yet, a dot sits on the ring's shoulder.
class SkillTile extends StatefulWidget {
  const SkillTile({
    required this.id,
    super.key,
    this.size = 40,
    double? strokeWidth,
  }) : strokeWidth = strokeWidth ?? size * 0.075;

  final SkillId id;

  final double size;
  final double strokeWidth;

  /// Room around the ring, so a 40px ring still has a 44pt-tall tap target
  /// and neighbouring rings sit 6pt apart.
  static const EdgeInsets padding = EdgeInsets.symmetric(
    horizontal: 3,
    vertical: 2,
  );

  /// The skill's name as a person would say it ("Stamina").
  static String spokenName(SkillId id) {
    final raw = id.name;
    if (raw.isEmpty) return raw;
    return raw[0] + raw.substring(1).toLowerCase();
  }

  /// How opaque the level badge's fill is: enough to keep the number
  /// readable, little enough that the ring's progress shows through it.
  static const double badgeOpacity = 0.55;

  /// How long a level-up pop runs.
  static const Duration popDuration = Duration(milliseconds: 900);

  /// 10 on the standard 40px ring, scaling with it, never under 9.
  double get _badgeFontSize => max(9, size * 0.25);

  double get _badgeHeight => _badgeFontSize + 5;

  /// How far the level badge hangs below the ring: about 40% of it, so it
  /// reads as pinned to the ring's bottom edge. The tile's bottom padding
  /// grows by this much so the badge stays inside the tap target.
  double get badgeOverhang => _badgeHeight * 0.4;

  @override
  State<SkillTile> createState() => _SkillTileState();
}

class _SkillTileState extends State<SkillTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop;

  /// The pop serial this ring last played, so a ring that mounts after a
  /// level-up does not pop for it.
  int _seenPop = 0;

  /// Up to 1.25× fast, then a springy settle back.
  static final _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.25,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 25,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.25,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.elasticOut)),
      weight: 75,
    ),
  ]);

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(vsync: this, duration: SkillTile.popDuration);
    _seenPop = readLevelUps(context)?.popSerial(widget.id) ?? 0;
  }

  @override
  void didUpdateWidget(SkillTile old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      _seenPop = readLevelUps(context)?.popSerial(widget.id) ?? 0;
      _pop.value = 0;
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    final size = widget.size;
    final strokeWidth = widget.strokeWidth;
    final padding = SkillTile.padding;
    final badgeOverhang = widget.badgeOverhang;
    final badgeOpacity = SkillTile.badgeOpacity;
    final badgeHeight = widget._badgeHeight;
    final badgeFontSize = widget._badgeFontSize;
    final spokenName = SkillTile.spokenName;

    final levelUps = watchLevelUps(context);
    final serial = levelUps?.popSerial(id) ?? 0;
    if (serial > _seenPop) {
      _seenPop = serial;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pop.forward(from: 0);
      });
    }
    final hasNew = levelUps?.hasNewFor(id) ?? false;

    final palette = context.palette;
    final controller = context.watch<PlayerDataController>();
    final progress = controller.getSkillProgress(id).clamp(0.0, 1.0);
    final level = controller.getSkillLevel(id);
    final color = skillRingColor(id);

    return Semantics(
      button: true,
      label: '${spokenName(id)}, level $level',
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          Navigator.of(context).push(
            ShellPageRoute(builder: (_) => SkillDetailScreen(skillId: id)),
          );
        },
        child: Padding(
          padding: padding.copyWith(bottom: padding.bottom + badgeOverhang),
          child: AnimatedBuilder(
            animation: _pop,
            builder: (context, child) {
              final t = _pop.value;
              if (t == 0 || t == 1) return child!;
              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: LevelUpSparkPainter(progress: t, color: color),
                    ),
                  ),
                  Transform.scale(scale: _scale.transform(t), child: child),
                  // the flash: the disc goes white and fades back
                  if (t < 0.4)
                    IgnorePointer(
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(
                            alpha: 0.85 * (1 - t / 0.4),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: SkillRingPainter(
                        progress: progress,
                        color: color,
                        track: palette.borderStrong,
                        fill: palette.surface,
                        strokeWidth: strokeWidth,
                      ),
                    ),
                  ),
                  IconRenderer<SkillId>(id: id, size: size * 0.5),
                  if (hasNew)
                    Positioned(
                      key: const ValueKey('skill-new-dot'),
                      top: 0,
                      right: 0,
                      child: Container(
                        width: max(7, size * 0.2),
                        height: max(7, size * 0.2),
                        decoration: BoxDecoration(
                          color: newMarkColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.bg, width: 1.5),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -badgeOverhang,
                    child: Center(
                      child: Container(
                        height: badgeHeight,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          // see-through, so the ring's progress shows behind
                          // the number where the badge straddles it
                          color: palette.bg.withValues(alpha: badgeOpacity),
                          border: Border.all(color: color, width: 1.5),
                          borderRadius: BorderRadius.circular(badgeHeight),
                        ),
                        child: Text(
                          '$level',
                          style: HearthText.ringNumber.copyWith(
                            color: palette.text,
                            fontSize: badgeFontSize,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws a level ring: the disc, a track, and [progress] of the circle
/// from 12 o'clock with round ends. Full progress draws a closed ring.
class SkillRingPainter extends CustomPainter {
  const SkillRingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.fill,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color track;
  final Color fill;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    // the stroke sits a little inside the disc's edge: radius 17 on a 40 disc
    final radius = outer * 0.85;

    canvas.drawCircle(center, outer, Paint()..color = fill);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    if (progress >= 1.0) {
      canvas.drawCircle(center, radius, stroke..color = color);
      return;
    }

    canvas.drawCircle(center, radius, stroke..color = track);
    if (progress <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      stroke
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(SkillRingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.track != track ||
      old.fill != fill ||
      old.strokeWidth != strokeWidth;
}

/// A level-up's burst: square pixel sparks in the skill's colour flying
/// out from the ring and fading, painted past the ring's own bounds.
class LevelUpSparkPainter extends CustomPainter {
  const LevelUpSparkPainter({required this.progress, required this.color});

  /// 0 to 1 through the pop.
  final double progress;
  final Color color;

  static const int _count = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    // fast out, easing as they go
    final travel = Curves.easeOutCubic.transform(progress);
    final fade = (1 - progress).clamp(0.0, 1.0);
    for (var i = 0; i < _count; i++) {
      // every other spark a little longer, smaller and white, so the burst
      // has some sparkle rather than reading as a ring of dots
      final long = i.isOdd;
      final angle = 2 * pi * i / _count + (long ? pi / _count : 0);
      final dist = r * (0.7 + travel * (long ? 1.1 : 0.8));
      final side = r * (long ? 0.14 : 0.2) * (1 - progress * 0.5);
      final p = center + Offset(cos(angle), sin(angle)) * dist;
      canvas.drawRect(
        Rect.fromCenter(center: p, width: side, height: side),
        Paint()..color = (long ? Colors.white : color).withValues(alpha: fade),
      );
    }
  }

  @override
  bool shouldRepaint(LevelUpSparkPainter old) =>
      old.progress != progress || old.color != color;
}
