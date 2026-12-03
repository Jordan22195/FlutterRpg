import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../catalogs/entities/entities.dart';
import '../theme/hearth_theme.dart';
import '../theme/zone_palette.dart';
import 'node_tile.dart';
import 'sprite_frame.dart';

/// One entity a node feeds, as its stage draws it: in full once [known],
/// a "?" until then.
typedef NodeStageEntry = ({EntityId entity, bool known});

/// Where one entity stands on a node's stage: the box its sprite fills,
/// the point its feet touch the platform, and how near the front it is
/// (0 at the back, 1 at the front), which sets its size, brightness and
/// draw order.
typedef NodeStagePlacement = ({Rect sprite, Offset foot, double depth});

/// How a node's stage lays out what it feeds: every entity stands on one
/// flat oval platform, staggered by depth so each stands in the gaps of
/// the row in front of it and none is hidden. The first, the entity the
/// node is named for, takes the lead slot near the front centre, which
/// nothing covers.
class NodeStageLayout {
  const NodeStageLayout._();

  /// The slots for each count, as (x, depth): x runs 0..1 across the
  /// platform's usable width at that depth. The front pair fills first,
  /// the lead (always first) and one beside it nearer still; the rest
  /// stand behind, in the gaps of the row in front. Picked so the lead is
  /// never covered and no other entity is more than about 40% covered.
  static const _front = [(0.45, 0.88), (0.88, 1.0)];
  static const Map<int, List<(double, double)>> slots = {
    1: [(0.5, 0.85)],
    2: _front,
    3: [..._front, (0.68, 0.1)],
    4: [..._front, (0.12, 0.08), (0.68, 0.04)],
    5: [..._front, (0.0, 0.46), (0.22, 0.0), (0.68, 0.04)],
    6: [..._front, (0.0, 0.46), (0.95, 0.48), (0.22, 0.0), (0.68, 0.04)],
  };

  /// How tall a node's stage panel stands: taller than a lone sprite's,
  /// for the platform and its group.
  static const double stageHeight = 200;

  /// The most a stage lays out; past it the rest are left off.
  static int get maxEntities => slots.length;

  /// The platform's oval in a stage of [size]: wide and flat, low in it.
  static Rect platform(Size size) => Rect.fromCenter(
    center: Offset(size.width / 2, size.height * 0.7),
    width: size.width * 0.92,
    height: size.height * 0.38,
  );

  /// How tall the lead sprite stands at the front of a stage [height]
  /// tall, and any other; each shrinks toward the back.
  static double leadSize(double height) => height * 0.52;
  static double otherSize(double height) => height * 0.42;

  /// Where [count] entities stand in a stage of [size], lead first.
  static List<NodeStagePlacement> place(int count, Size size) {
    final n = count.clamp(0, maxEntities);
    if (n == 0) return const [];
    final oval = platform(size);
    final a = oval.width / 2;
    final b = oval.height / 2;
    return [
      for (final (i, (x, d)) in slots[n]!.indexed)
        () {
          // feet keep to the middle of the oval's depth, and to 78% of
          // its half-width at that depth, so none stands on the rim
          final footY = oval.center.dy - b * 0.5 + d * b * 1.05;
          final dy = (footY - oval.center.dy) / b;
          final half = a * math.sqrt(math.max(0, 1 - dy * dy));
          final footX = oval.center.dx + (x - 0.5) * 2 * half * 0.78;
          final base = i == 0 ? leadSize(size.height) : otherSize(size.height);
          final s = base * (0.66 + 0.34 * d);
          return (
            sprite: Rect.fromLTWH(footX - s / 2, footY - s * 0.93, s, s),
            foot: Offset(footX, footY),
            depth: d,
          );
        }(),
    ];
  }
}

/// A node's stage: what it feeds standing on one flat oval platform, laid
/// out by [NodeStageLayout]. Each entity casts its own small shadow, and
/// the further back it stands the smaller and dimmer it is. The platform
/// takes the zone palette's scene colour, so it follows the theme.
class NodeStage extends StatelessWidget {
  const NodeStage({super.key, required this.entries});

  /// What the node feeds, lead first.
  final List<NodeStageEntry> entries;

  /// Whether the oval platform is drawn under the group. Off for now: the
  /// entities keep their slots and contact shadows on the bare stage.
  static const showPlatform = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final oval = NodeStageLayout.platform(size);
        final placed = NodeStageLayout.place(entries.length, size);
        // drawn back to front
        final order = [for (var i = 0; i < placed.length; i++) i]
          ..sort((x, y) => placed[x].depth.compareTo(placed[y].depth));
        return SizedBox.fromSize(
          size: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (showPlatform)
                Positioned.fromRect(
                  rect: oval,
                  child: DecoratedBox(
                    key: const ValueKey('explore-node-platform'),
                    decoration: ShapeDecoration(
                      shape: const OvalBorder(),
                      color: platformColor(palette),
                    ),
                  ),
                ),
              for (final i in order) ..._entity(i, entries[i], placed[i]),
            ],
          ),
        );
      },
    );
  }

  /// The platform's one flat colour, off the zone's scene colour.
  static Color platformColor(ZonePalette p) => Color.lerp(p.scene, p.bg, 0.3)!;

  List<Widget> _entity(int i, NodeStageEntry e, NodeStagePlacement p) {
    final s = p.sprite.width;
    final shadowW = s * 0.58;
    final shadowH = math.max(5.0, s * 0.12);
    final bright = 0.72 + 0.28 * p.depth;
    return [
      Positioned(
        left: p.foot.dx - shadowW / 2,
        top: p.foot.dy - shadowH / 2,
        width: shadowW,
        height: shadowH,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: const OvalBorder(),
            color: Colors.black.withValues(alpha: 0.3 + 0.15 * p.depth),
          ),
        ),
      ),
      Positioned.fromRect(
        key: ValueKey('explore-node-slot-$i'),
        rect: p.sprite,
        child: e.known
            ? ColorFiltered(
                colorFilter: ColorFilter.matrix([
                  bright, 0, 0, 0, 0, //
                  0, bright, 0, 0, 0, //
                  0, 0, bright, 0, 0, //
                  0, 0, 0, 1, 0, //
                ]),
                child: SpriteFrame.sprite(e.entity, size: s),
              )
            : Padding(
                padding: EdgeInsets.only(top: s * 0.2),
                child: UnknownFind(size: s * 0.6),
              ),
      ),
    ];
  }
}
